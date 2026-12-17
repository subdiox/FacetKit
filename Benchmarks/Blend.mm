#import "../Sources/FKNative/BlendState.h"
#include "MetalShaderTypes.h"
#import <Metal/Metal.h>
#include <algorithm>
#include <random>
#import <simd/simd.h>
#include <vector>
static constexpr int W = 128, H = 64, N = W * H;
static NSString *vertexSource = @R"(
#include <metal_stdlib>
using namespace metal;
struct Payload {float4 position [[position]];float2 texCoord;float2 blendCoord;float4 myPos;};
vertex Payload probe(uint id [[vertex_id]]){
 float2 uv=float2((id<<1)&2,id&2);
 return {float4(uv*float2(2,-2)+float2(-1,1),0,1),uv,uv,float4(uv,0,1)};
}
)";
int main(int argc, char **argv) {
  @autoreleasepool {
    if (argc != 3)
      return 2;
    auto dev = MTLCreateSystemDefaultDevice();
    auto queue = [dev newCommandQueue];
    NSError *error = nil;
    auto vertex =
        [[dev newLibraryWithSource:vertexSource options:nil
                             error:&error] newFunctionWithName:@"probe"];
    auto src = [NSString stringWithContentsOfFile:@(argv[2])
                                         encoding:NSUTF8StringEncoding
                                            error:&error];
    if (!src || !vertex) {
      NSLog(@"%@", error);
      return 3;
    }
    auto shader = [[src componentsSeparatedByString:@"@R\"("][1]
        componentsSeparatedByString:@")\";"][0];
    id<MTLLibrary> native[4];
    for (int i = 0; i < 4; i++) {
      auto opts = [MTLCompileOptions new];
      opts.preprocessorMacros =
          @{@"FK_PORTABLE" : @(i & 1),
            @"FK_ATLAS" : @(i >> 1)};
      native[i] = [dev newLibraryWithSource:shader options:opts error:&error];
      if (!native[i]) {
        NSLog(@"%@", error);
        return 4;
      }
    }
    auto texture = [&](MTLPixelFormat fmt) {
      auto d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:fmt
                                                                  width:W
                                                                 height:H
                                                              mipmapped:NO];
      d.storageMode = MTLStorageModeShared;
      d.usage = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead;
      return [dev newTextureWithDescriptor:d];
    };
    auto fg = texture(MTLPixelFormatRGBA32Float),
         bg = texture(MTLPixelFormatBGRA8Unorm),
         out = texture(MTLPixelFormatBGRA8Unorm),
         mask = texture(MTLPixelFormatR32Float),
         inv = texture(MTLPixelFormatR32Float),
         tile = texture(MTLPixelFormatRG32Float);
    std::vector<vector_float4> source(N), premul(N);
    std::vector<vector_float2> coverage(N);
    std::vector<float> alpha(N), inverse(N);
    std::vector<unsigned char> dst(N * 4), actual(N * 4), ref(N * 4);
    std::mt19937 rng(481);
    auto random = [&]() { return float(rng() % 256) / 255; };
    float edges[] = {0,     1,         0.25f,       0.5f,
                     0.75f, 1.f / 255, 254.f / 255, 0.000001f};
    for (int i = 0; i < N; i++) {
      float a = i < 4096 ? edges[i % 8] : random(),
            b = i < 4096 ? edges[i / 8 % 8] : random();
      auto rgb = [&](int k) {
        return i < 4096 ? edges[(i / k) % 8] : random();
      };
      source[i] = {rgb(64), rgb(512), rgb(8), a};
      premul[i] = source[i];
      premul[i].xyz *= a;
      alpha[i] = i < 4096 ? edges[(i / 64 + i / 8) % 8] : random();
      inverse[i] = 1 - alpha[i];
      coverage[i] = {1, alpha[i]};
      dst[4 * i + 3] = lroundf(b * 255);
      for (int j = 0; j < 3; j++)
        dst[4 * i + j] = lroundf(
            (i < 4096 ? edges[(i / (j == 1 ? 512 : 64) + j) % 8] : random()) *
            255 * (i >= 7168 ? 1 : b));
    }
    auto region = MTLRegionMake2D(0, 0, W, H);
    [bg replaceRegion:region
          mipmapLevel:0
            withBytes:dst.data()
          bytesPerRow:W * 4];
    [mask replaceRegion:region
            mipmapLevel:0
              withBytes:alpha.data()
            bytesPerRow:W * 4];
    [inv replaceRegion:region
           mipmapLevel:0
             withBytes:inverse.data()
           bytesPerRow:W * 4];
    [tile replaceRegion:region
            mipmapLevel:0
              withBytes:coverage.data()
            bytesPerRow:W * 8];
    auto sampler =
        [dev newSamplerStateWithDescriptor:[MTLSamplerDescriptor new]];
    NSArray *colors =
        [@"Normal Add AddGlow Darken Multiply ColorBurn LinearBurn Lighten "
         @"Screen ColorDodge Overlay SoftLight HardLight LinearLight Hue Color"
            componentsSeparatedByString:@" "];
    NSArray *alphas = [@"Over Atop Out ConjointOver DisjointOver"
        componentsSeparatedByString:@" "];
    int cases = 0, failures = 0, peak = 0;
    long long errors = 0, rounded = 0;
    id<MTLRenderPipelineState> cache[4][5] = {};
    for (int c = -2; c < 16; c++)
      for (int a = 0; a < (c < 0 ? 1 : 5); a++)
        for (int m = 0; m < 3; m++)
          for (int pm = 0; pm < 2; pm++)
            @autoreleasepool {
              int code = 256 * a + (c < 0 ? -c : c ? c + 2 : 0);
              bool classic = code < 3;
              NSString *name =
                  [NSString stringWithFormat:@"FragShaderSrc%@%@%@",
                                             m == 0   ? @""
                                             : m == 1 ? @"Mask"
                                                      : @"MaskInverted",
                                             pm ? @"PremultipliedAlpha" : @"",
                                             classic ? @"" : @"Blend"];
              NSString *filename =
                  classic ? @"MetalShaders"
                          : [NSString stringWithFormat:@"%@%@%@", name,
                                                       colors[c], alphas[a]];
              NSURL *url = [NSURL
                  fileURLWithPath:[NSString stringWithFormat:@"%s/%@.metallib",
                                                             argv[1],
                                                             filename]];
              auto lib = [dev newLibraryWithURL:url error:&error];
              auto fragment = [lib newFunctionWithName:name];
              if (!fragment) {
                NSLog(@"%@ %@ %@", filename, name, error);
                return 5;
              }
              [fg replaceRegion:region
                    mipmapLevel:0
                      withBytes:(pm ? premul : source).data()
                    bytesPerRow:W * 16];
              for (int style = 0; style < 2; style++) {
                float opacity = style ? .63f : 1;
                vector_float4 mul = style ? vector_float4{.3, .6, .9, 1}
                                          : vector_float4{1, 1, 1, 1};
                vector_float4 screen =
                    style ? vector_float4{.1, .4, .7, 0} : vector_float4{};
                CubismShaderUniforms u = {};
                u.multiplyColor = mul;
                u.screenColor = screen;
                u.channelFlag = {1, 0, 0, 0};
                float f = pm ? opacity : 1;
                u.baseColor = {f, f, f, opacity};
                vector_float4 params[] = {
                    mul,
                    screen,
                    {opacity, float(m != 0), float(m == 2), float(code)}};
                params[0].w = pm;
                for (int k = -1; k < 4; k++)
                  @autoreleasepool {
                    int slot = classic ? code : 4;
                    id<MTLRenderPipelineState> pipe =
                        k >= 0 ? cache[k][slot] : nil;
                    if (!pipe) {
                      auto d = [MTLRenderPipelineDescriptor new];
                      d.vertexFunction =
                          k < 0 ? vertex
                                : [native[k]
                                      newFunctionWithName:@"compositeVertex"];
                      d.fragmentFunction =
                          k < 0
                              ? fragment
                              : [native[k]
                                    newFunctionWithName:classic ? @"paint"
                                                                : @"advanced"];
                      auto att = d.colorAttachments[0];
                      att.pixelFormat = out.pixelFormat;
                      if (k == 0) {
                        d.colorAttachments[1].pixelFormat = tile.pixelFormat;
                        d.colorAttachments[1].writeMask = MTLColorWriteMaskNone;
                      }
                      if (k >= 0)
                        FKBlendState(att, slot);
                      else if (classic) {
                        att.blendingEnabled = YES;
                        att.sourceRGBBlendFactor =
                            code == 2 ? MTLBlendFactorDestinationColor
                                      : MTLBlendFactorOne;
                        att.destinationRGBBlendFactor =
                            code == 1 ? MTLBlendFactorOne
                                      : MTLBlendFactorOneMinusSourceAlpha;
                        att.sourceAlphaBlendFactor =
                            code ? MTLBlendFactorZero : MTLBlendFactorOne;
                        att.destinationAlphaBlendFactor =
                            code ? MTLBlendFactorOne
                                 : MTLBlendFactorOneMinusSourceAlpha;
                      }
                      pipe = [dev newRenderPipelineStateWithDescriptor:d
                                                                 error:&error];
                      if (!pipe) {
                        NSLog(@"%@ %@", name, error);
                        return 6;
                      }
                      if (k >= 0)
                        cache[k][slot] = pipe;
                    }
                    [out replaceRegion:region
                           mipmapLevel:0
                             withBytes:dst.data()
                           bytesPerRow:W * 4];
                    auto pass = [MTLRenderPassDescriptor renderPassDescriptor];
                    pass.colorAttachments[0].texture = out;
                    pass.colorAttachments[0].loadAction = MTLLoadActionLoad;
                    pass.colorAttachments[0].storeAction = MTLStoreActionStore;
                    if (k == 0) {
                      pass.colorAttachments[1].texture = tile;
                      pass.colorAttachments[1].loadAction = MTLLoadActionLoad;
                      pass.colorAttachments[1].storeAction =
                          MTLStoreActionStore;
                    }
                    auto cmd = [queue commandBuffer];
                    auto enc = [cmd renderCommandEncoderWithDescriptor:pass];
                    [enc setRenderPipelineState:pipe];
                    [enc setFragmentSamplerState:sampler atIndex:0];
                    [enc setFragmentSamplerState:sampler atIndex:1];
                    [enc setFragmentTexture:fg atIndex:0];
                    if (k < 0) {
                      [enc setFragmentBytes:&u length:sizeof(u) atIndex:2];
                      if (m)
                        [enc setFragmentTexture:inv atIndex:1];
                      if (!classic)
                        [enc setFragmentTexture:bg atIndex:m ? 2 : 1];
                    } else {
                      vector_float4 cell = {0, 0, 1, 1};
                      [enc setFragmentBytes:params
                                     length:sizeof(params)
                                    atIndex:0];
                      [enc setFragmentBytes:&cell
                                     length:sizeof(cell)
                                    atIndex:1];
                      [enc setFragmentTexture:mask atIndex:1];
                      [enc setFragmentTexture:bg atIndex:2];
                    }
                    [enc drawPrimitives:MTLPrimitiveTypeTriangle
                            vertexStart:0
                            vertexCount:3];
                    [enc endEncoding];
                    [cmd commit];
                    [cmd waitUntilCompleted];
                    if (cmd.status != MTLCommandBufferStatusCompleted) {
                      NSLog(@"%@", cmd.error);
                      return 7;
                    }
                    [out getBytes:(k < 0 ? ref : actual).data()
                        bytesPerRow:W * 4
                         fromRegion:region
                        mipmapLevel:0];
                    if (k < 0)
                      continue;
                    cases++;
                    int worst = 0, idx = 0;
                    for (int i = 0; i < N * 4; i++) {
                      int diff = abs(int(ref[i]) - actual[i]);
                      if (diff > worst) {
                        worst = diff;
                        idx = i;
                      }
                      errors += diff > 1;
                      rounded += diff == 1;
                    }
                    peak = std::max(peak, worst);
                    if (worst > 1) {
                      failures++;
                      if (k == 0)
                        printf("FAIL %s %s mask=%d pm=%d style=%d peak=%d i=%d "
                               "expected=%d got=%d\n",
                               c < 0 ? "legacy" : [colors[c] UTF8String],
                               [alphas[a] UTF8String], m, pm, style, worst, idx,
                               ref[idx], actual[idx]);
                    }
                  }
              }
            }
    printf("cases=%d pixels=%d failures=%d peak=%d above1=%lld one=%lld\n",
           cases, cases * N, failures, peak, errors, rounded);
    return failures || cases != 3936;
  }
}
