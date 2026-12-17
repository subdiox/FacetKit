#import "BlendState.h"
#import "FKNative.h"
#include <Live2DCubismCore.h>
#include <algorithm>
#include <cmath>
#include <numeric>
#include <vector>

#if TARGET_OS_OSX && __has_include("../../Vendor/FKShader.h")
#include "../../Vendor/FKShader.h"
#define FK_CACHED_SHADER 1
#endif

static NSString *source = @R"(
#include <metal_stdlib>
using namespace metal;
struct V { float4 p [[position]]; float2 uv; };
vertex V mesh(uint i [[vertex_id]], device const float2 *p [[buffer(0)]],
 device const float2 *uv [[buffer(1)]], constant float4x4 &s [[buffer(2)]]) {
 return {s*float4(p[i],0,1),float2(uv[i].x,1-uv[i].y)};
}
struct Params { float4 mul, screen, data; };
#if !FK_PORTABLE && !FK_ATLAS
struct Coverage { float2 pair [[color(1), raster_order_group(0)]]; };
#endif

#if FK_PORTABLE || FK_ATLAS
fragment float4 cover(V v [[stage_in]], sampler linearFilter [[sampler(0)]],texture2d<float> t [[texture(0)]]) {
 return float4(t.sample(linearFilter,v.uv).a);
}
#else
fragment Coverage cover(V v [[stage_in]], sampler linearFilter [[sampler(0)]], texture2d<float> t [[texture(0)]],
 constant Params &a [[buffer(0)]], Coverage old) {
 float prev=old.pair.x==a.data.y ? old.pair.y : 0;
 float alpha=t.sample(linearFilter,v.uv).a;
 return {float2(a.data.y,prev+(1-prev)*alpha)};
}
#endif
fragment float4 paint(V v [[stage_in]], sampler linearFilter [[sampler(0)]], texture2d<float> t [[texture(0)]],
 constant Params &a [[buffer(0)]],
#if FK_ATLAS
 texture2d<float> mask [[texture(1)]],constant float4 &cell [[buffer(1)]]) {
#elif FK_PORTABLE
 texture2d<float> mask [[texture(1)]]) {
#else
 Coverage mask) {
#endif
 float4 c=t.sample(linearFilter,v.uv);
 float baseAlpha=a.mul.w>0?c.a:1;
 c.rgb*=a.mul.rgb;
 c.rgb+=(baseAlpha-c.rgb)*a.screen.rgb;
#if FK_ATLAS
 float m=a.data.y==0?1:mask.read(uint2(cell.xy+v.p.xy*cell.zw)).r;
#elif FK_PORTABLE
 float m=a.data.y==0?1:mask.read(uint2(v.p.xy)).r;
#else
 float m=a.data.y==0 ? 1 : (mask.pair.x==a.data.y ? mask.pair.y : 0);
#endif
 float weight=a.data.x*(a.data.z>0?1-m:m);
 return float4(c.rgb*(a.mul.w>0?weight:c.a*weight),c.a*weight);
}
vertex V compositeVertex(uint i [[vertex_id]]) {
 float2 uv=float2((i<<1)&2,i&2);
 return {float4(uv*float2(2,-2)+float2(-1,1),0,1),uv};
}
float lum(float3 c){return dot(c,float3(.30,.59,.11));}
float3 tint(float3 hue,float3 base,bool keepSat){
 float span=max3(hue.x,hue.y,hue.z)-min3(hue.x,hue.y,hue.z);
 if(keepSat){
   float3 shifted=hue-min3(hue.x,hue.y,hue.z);
   hue=span>0 ? shifted*(max3(base.x,base.y,base.z)-min3(base.x,base.y,base.z))/span : float3(0);
 }
 float l=lum(base);
 float3 q=hue+(l-lum(hue));
 l=lum(q);
 float low=min3(q.x,q.y,q.z),high=max3(q.x,q.y,q.z);
 if(low<0)q=l+(q-l)*l/(l-low);
 if(high>1)q=l+(q-l)*(1-l)/(high-l);
 return q;
}
float3 blendRGB(int mode,float3 s,float3 d){
 switch(mode){
 case 3:return saturate(s+d);
 case 4:return s+d;
 case 5:return min(s,d);
 case 6:return s*d;
 case 7:{
   float3 burn=select(1-min(float3(1),(1-d)/s),float3(0),abs(s)<1e-6f);
   return select(burn,float3(1),abs(d-1)<1e-6f);
 }
 case 8:return max(float3(0),s+d-1);
 case 9:return max(s,d);
 case 10:return 1-(1-s)*(1-d);
 case 11:return saturate(d/max(1-s,1e-6f));
 case 12:return select(2*s*d,1-2*(1-s)*(1-d),d>.5);
 case 13:{
   float3 f=select(((16*d-12)*d+4)*d,sqrt(d),d>.25);
   return d+(2*s-1)*select(d*(1-d),f-d,s>.5);
 }
 case 14:return select(2*s*d,1-2*(1-s)*(1-d),s>.5);
 case 15:return select(max(float3(0),2*s+d-1),min(float3(1),2*(s-.5f)+d),s>=.5f);
 case 16:return tint(s,d,true);
 case 17:return tint(s,d,false);
 default:return s;
 }
}
fragment float4 advanced(V v [[stage_in]], sampler linearFilter [[sampler(0)]], texture2d<float> t [[texture(0)]],
 constant Params &a [[buffer(0)]],
#if FK_ATLAS
 constant float4 &cell [[buffer(1)]],texture2d<float> mask [[texture(1)]],
 #if FK_PORTABLE
 texture2d<float> background [[texture(2)]]) {
 float4 dst=background.read(uint2(v.p.xy));
 #else
 float4 dst [[color(0)]]) {
 #endif
#elif FK_PORTABLE
 texture2d<float> mask [[texture(1)]],texture2d<float> background [[texture(2)]]) {
 float4 dst=background.read(uint2(v.p.xy));
#else
 Coverage mask,float4 dst [[color(0)]]) {
#endif
 float4 src=t.sample(linearFilter,v.uv);
 float3 s=src.rgb*a.mul.rgb;
 s=(s+a.screen.rgb*(a.mul.w>0?src.a:1))-s*a.screen.rgb;
 if(a.mul.w>0)s=src.a*a.data.x<1e-5f?float3(0):s*a.data.x/(src.a*a.data.x);
 float3 d=dst.a<1e-5f?float3(0):dst.rgb/dst.a;
#if FK_ATLAS
 float m=a.data.y==0?1:mask.read(uint2(cell.xy+v.p.xy*cell.zw)).r;
#elif FK_PORTABLE
 float m=a.data.y==0?1:mask.read(uint2(v.p.xy)).r;
#else
 float m=a.data.y==0?1:(mask.pair.x==a.data.y?mask.pair.y:0);
#endif
 float x=src.a*a.data.x*(a.data.z>0?1-m:m),y=dst.a;
 int code=int(a.data.w);
 if(code==1)return float4(dst.rgb+s*x,y);
 if(code==2)return float4(dst.rgb*(1-x+s*x),y);
 float overlap=x*y;
 int alpha=code>>8;
 if(alpha==3)overlap=min(x,y);
 if(alpha==4)overlap=max(x+y-1,0.f);
 float dstOnly=y-overlap,srcOnly=x-overlap;
 if(alpha==1||alpha==2)srcOnly=0;
 if(alpha==2)return float4(dstOnly*d,dstOnly);
 return float4(blendRGB(code&255,s,d)*overlap+srcOnly*s+dstOnly*d, overlap+srcOnly+dstOnly);
}
)";

struct FKStyle {
  vector_float3 multiply = {-1, -1, -1};
  vector_float3 screen = {-1, -1, -1};
  int cull = -1;
};
@implementation FKRenderer {
  std::vector<FKStyle> styles;
  std::vector<int> repeats;
  id<MTLDevice> device;
  id<MTLCommandQueue> queue;
  NSArray<id<MTLTexture>> *images;
  FKFree releaseBlock;
  void *bytes, *storage;
  csmModel *model;
  matrix_float4x4 transform;
  id<MTLSamplerState> filter;
  id<MTLRenderPipelineState> pipe[6];
  NSMutableArray<id<MTLTexture>> *layers;
  std::vector<int> parents;
  std::vector<std::vector<int>> groups;
  id<MTLTexture> coverage, background;
  bool portable;
  int atlasSide, atlasColumns;
  bool highPrecision;
  std::vector<int> cells, representatives;
  id<MTLBuffer> vertices[3], uv, indices;
  std::vector<int> vo, io, order, maskGroup;
  std::vector<unsigned char> dirty;
  std::vector<vector_float4> limitsXY;
  std::vector<unsigned char> activeGroups;

  dispatch_semaphore_t fence;
  unsigned frame;
}
- (void)dealloc {
  if (bytes)
    releaseBlock(bytes);
  if (storage)
    releaseBlock(storage);
}
- (instancetype)initWithDevice:(id<MTLDevice>)dev
                           moc:(NSData *)data
                      textures:(NSArray<id<MTLTexture>> *)textures {
  return [self initWithDevice:dev
                          moc:data
                     textures:textures
                     allocate:nullptr
                releaseMemory:nullptr];
}
+ (FKLog)installLog:(FKLog)callback {
  auto old = csmGetLogFunction();
  csmSetLogFunction(callback);
  return old;
}
- (instancetype)initWithDevice:(id<MTLDevice>)dev
                           moc:(NSData *)data
                      textures:(NSArray<id<MTLTexture>> *)textures
                      allocate:(FKAlloc)allocate
                 releaseMemory:(FKFree)releaseMemory {
  self = [super init];
  if (!self)
    return nil;
  if (bool(allocate) != bool(releaseMemory))
    return nil;
  releaseBlock = releaseMemory ?: free;
  auto reserve = [&](void **p, size_t size) {
    if (!allocate)
      return posix_memalign(p, 64, size) != 0;
    *p = allocate(size, 64);
    return !*p || uintptr_t(*p) % 64 != 0;
  };
  device = dev;
  queue = [dev newCommandQueue];
  if (!queue)
    return nil;
  _globalRepeat = _globalCull = -1;
  _tintColor = {1, 1, 1};
  _zoom = 1;
  _opacity = 1;
  self.anisotropy = 1;
  if (!data || data.length < 64 || data.length > 64000000 ||
      reserve(&bytes, data.length))
    return nil;
  memcpy(bytes, data.bytes, data.length);
  if (!csmHasMocConsistency(bytes, (unsigned)data.length))
    return nil;
  auto moc = csmReviveMocInPlace(bytes, (unsigned)data.length);
  if (!moc)
    return nil;
  auto size = csmGetSizeofModel(moc);
  if (reserve(&storage, size))
    return nil;
  model = csmInitializeModelInPlace(moc, storage, size);
  if (!model)
    return nil;
  if (csmGetDrawableCount(model) < 1) {
    NSLog(@"Unsupported model with %d offscreen groups and %d drawables",
          csmGetOffscreenCount(model), csmGetDrawableCount(model));
    return nil;
  }

  for (int i = 0; i < csmGetDrawableCount(model); ++i) {
    auto index = csmGetDrawableTextureIndices(model)[i];
    if (index < 0 || index >= textures.count || textures[index].device != dev)
      return nil;
  }
  NSMutableArray *names = [NSMutableArray array],
                 *parts = [NSMutableArray array];
  for (int i = 0; i < csmGetParameterCount(model); ++i)
    [names addObject:@(csmGetParameterIds(model)[i])];
  for (int i = 0; i < csmGetPartCount(model); ++i)
    [parts addObject:@(csmGetPartIds(model)[i])];
  _parameters = [names copy];
  _parts = [parts copy];
  images = [textures copy];

  portable = ![dev supportsFamily:MTLGPUFamilyApple4] ||
             !dev.rasterOrderGroupsSupported;
#ifdef FK_TEST_PORTABLE
  portable = true;
#endif
  if (![self configureAtlas:0 columns:0 highPrecision:NO])
    return nil;
  int n = csmGetDrawableCount(model);
  // Each bit tracks a separate in-flight Metal buffer, including hidden meshes.
  dirty.assign(n, 7);
  maskGroup.assign(n, -1);
  auto counts = csmGetDrawableMaskCounts(model);
  auto masks = csmGetDrawableMasks(model);
  for (int i = 0; i < n; i++) {
    if (!counts[i])
      continue;
    maskGroup[i] = i;
    for (int j = 0; j < i; j++) {
      if (counts[j] == counts[i] &&
          std::equal(masks[i], masks[i] + counts[i], masks[j])) {
        maskGroup[i] = maskGroup[j];
        break;
      }
    }
  }
  cells.assign(n + csmGetOffscreenCount(model), -1);
  for (int i = 0; i < n; i++)
    if (maskGroup[i] >= 0) {
      if (maskGroup[i] == i) {
        cells[i] = int(representatives.size());
        representatives.push_back(i);
      } else
        cells[i] = cells[maskGroup[i]];
    }
  for (int j = 0; j < csmGetOffscreenCount(model); ++j)
    if (csmGetOffscreenMaskCounts(model)[j]) {
      cells[n + j] = int(representatives.size());
      representatives.push_back(n + j);
    }
  order.resize(n);
  std::iota(order.begin(), order.end(), 0);
  vo.push_back(0);
  io.push_back(0);
  for (int i : order) {
    vo.push_back(vo.back() + 8 * csmGetDrawableVertexCounts(model)[i]);
    io.push_back(io.back() + 2 * csmGetDrawableIndexCounts(model)[i]);
  }
  for (auto &b : vertices)
    b = [dev newBufferWithLength:vo.back()
                         options:MTLResourceStorageModeShared];
  uv = [dev newBufferWithLength:vo.back() options:MTLResourceStorageModeShared];
  indices = [dev newBufferWithLength:io.back()
                             options:MTLResourceStorageModeShared];
  if (!indices || !uv || !vertices[0] || !vertices[1] || !vertices[2])
    return nil;
  for (int i : order) {
    memcpy((char *)uv.contents + vo[i], csmGetDrawableVertexUvs(model)[i],
           vo[i + 1] - vo[i]);
    memcpy((char *)indices.contents + io[i], csmGetDrawableIndices(model)[i],
           io[i + 1] - io[i]);
  }
  int count = csmGetOffscreenCount(model);
  _offscreenCount = count;
  styles.resize(n + count);
  repeats.assign(csmGetParameterCount(model), -1);
  NSMutableArray *drawables = [NSMutableArray array];
  for (int i = 0; i < n; i++)
    [drawables addObject:@(csmGetDrawableIds(model)[i])];
  _drawables = [drawables copy];
  csmVector2 canvas, origin;
  float unit;
  csmReadCanvasInfo(model, &canvas, &origin, &unit);
  if (!(unit > 0 && canvas.X > 0 && canvas.Y > 0))
    return nil;
  _canvas = CGSizeMake(canvas.X / unit, canvas.Y / unit);
  csmUpdateModel(model);
  if (count) {
    layers = [NSMutableArray new];
    auto owner = csmGetOffscreenOwnerIndices(model);
    auto parent = csmGetPartParentPartIndices(model);
    auto group = csmGetPartOffscreenIndices(model);
    auto part = csmGetDrawableParentPartIndices(model);
    groups.resize(count + 1);
    limitsXY.resize(n);
    activeGroups.resize(count);
    for (int i = 0; i < n + count; i++) {
      int p = i < n ? part[i] : parent[owner[i - n]];
      while (p >= 0 && group[p] < 0)
        p = parent[p];
      parents.push_back(p < 0 ? count : group[p]);
    }
    order.resize(n + count);
  }
  fence = dispatch_semaphore_create(3);

  return self;
}
+ (unsigned)coreVersion {
  return csmGetVersion();
}
+ (unsigned)latestVersion {
  return csmGetLatestMocVersion();
}
+ (unsigned)versionOf:(NSData *)data {
  void *p = nullptr;
  if (data.length < 64 || data.length > 64000000 ||
      posix_memalign(&p, 64, data.length))
    return 0;
  memcpy(p, data.bytes, data.length);
  unsigned result = csmHasMocConsistency(p, (unsigned)data.length)
                        ? csmGetMocVersion(p, (unsigned)data.length)
                        : 0;
  free(p);
  return result;
}
- (NSInteger)parent:(NSInteger)i {
  return i >= 0 && i < _parts.count ? csmGetPartParentPartIndices(model)[i]
                                    : -1;
}
- (NSInteger)partLayer:(NSInteger)i {
  return i >= 0 && i < _parts.count ? csmGetPartOffscreenIndices(model)[i] : -1;
}
- (NSInteger)parameterKind:(NSInteger)i {
  return i >= 0 && i < _parameters.count ? csmGetParameterTypes(model)[i] : -1;
}
- (BOOL)repeating:(NSInteger)i {
  if (i < 0 || i >= repeats.size())
    return NO;
  return _globalRepeat >= 0 ? _globalRepeat != 0
         : repeats[i] < 0   ? csmGetParameterRepeats(model)[i] != 0
                            : repeats[i] != 0;
}
- (FKNode)node:(NSInteger)i {
  int n = csmGetDrawableCount(model);
  if (i < 0 || i >= n + _offscreenCount)
    return {};
  bool mesh = i < n;
  int j = int(mesh ? i : i - n);
  auto m = mesh ? csmGetDrawableMultiplyColors(model)[j]
                : csmGetOffscreenMultiplyColors(model)[j];
  auto s = mesh ? csmGetDrawableScreenColors(model)[j]
                : csmGetOffscreenScreenColors(model)[j];
  return {mesh ? csmGetDrawableParentPartIndices(model)[j]
               : csmGetOffscreenOwnerIndices(model)[j],
          csmGetRenderOrders(model)[i],
          mesh ? csmGetDrawableDrawOrders(model)[j] : -1,
          mesh ? csmGetDrawableTextureIndices(model)[j] : -1,
          mesh ? csmGetDrawableBlendModes(model)[j]
               : csmGetOffscreenBlendModes(model)[j],
          mesh ? csmGetDrawableConstantFlags(model)[j]
               : csmGetOffscreenConstantFlags(model)[j],
          mesh ? csmGetDrawableDynamicFlags(model)[j] : 0,
          mesh ? csmGetDrawableOpacities(model)[j]
               : csmGetOffscreenOpacities(model)[j],
          {m.X, m.Y, m.Z},
          {s.X, s.Y, s.Z}};
}
- (NSData *)geometry:(NSInteger)i channel:(NSInteger)c {
  int n = csmGetDrawableCount(model);
  if (i < 0 || i >= n + _offscreenCount)
    return [NSData data];
  if (i >= n) {
    i -= n;
    return [NSData dataWithBytes:csmGetOffscreenMasks(model)[i]
                          length:4 * csmGetOffscreenMaskCounts(model)[i]];
  }
  switch (c) {
  case 0:
    return [NSData dataWithBytes:csmGetDrawableVertexPositions(model)[i]
                          length:vo[i + 1] - vo[i]];
  case 1:
    return [NSData dataWithBytes:csmGetDrawableVertexUvs(model)[i]
                          length:vo[i + 1] - vo[i]];
  case 2:
    return [NSData dataWithBytes:csmGetDrawableIndices(model)[i]
                          length:io[i + 1] - io[i]];
  default:
    return [NSData dataWithBytes:csmGetDrawableMasks(model)[i]
                          length:4 * csmGetDrawableMaskCounts(model)[i]];
  }
}
- (id<MTLTexture>)image:(NSInteger)i {
  return i >= 0 && i < images.count ? images[i] : nil;
}
- (BOOL)bind:(id<MTLTexture>)texture slot:(NSInteger)i {
  if (i < 0 || i >= images.count || texture.device != device ||
      texture.textureType != MTLTextureType2D || texture.framebufferOnly ||
      texture.storageMode == MTLStorageModeMemoryless ||
      (texture.usage && !(texture.usage & MTLTextureUsageShaderRead)))
    return NO;
  NSMutableArray *updated = [images mutableCopy];
  updated[i] = texture;
  images = updated;
  return YES;
}
- (BOOL)configureAtlas:(NSInteger)side
               columns:(NSInteger)columns
         highPrecision:(BOOL)high {
  if (side < 0 || side > 8192 || columns < 0 || columns > 8192)
    return NO;
  if (side) {
    if (!columns)
      columns = std::max(1, int(ceil(sqrt(double(representatives.size())))));
    if (side / columns < 2 ||
        side / std::max(1,
                        int((representatives.size() + columns - 1) / columns)) <
            2)
      return NO;
  }
  id<MTLRenderPipelineState> candidate[6];
  NSError *err = nil;
  auto dev = device;
  auto options = [MTLCompileOptions new];
  options.preprocessorMacros =
      @{@"FK_PORTABLE" : @(int(portable)), @"FK_ATLAS" : @(int(side > 0))};
  id<MTLLibrary> lib = nil;
#if FK_CACHED_SHADER
  if (!side && !portable) {
    uint64_t hash = 14695981039346656037ULL;
    for (auto p = source.UTF8String; *p; p++)
      hash = (hash ^ uint8_t(*p)) * 1099511628211ULL;
    if (hash == shaderHash) {
      auto binary =
          dispatch_data_create(shaderData, sizeof(shaderData), nullptr,
                               DISPATCH_DATA_DESTRUCTOR_DEFAULT);
      lib = [dev newLibraryWithData:binary error:&err];
    }
  }
#endif
  bool offline = lib != nil;
  if (!lib)
    lib = [dev newLibraryWithSource:source options:options error:&err];
  if (!lib) {
    NSLog(@"%@", err);
    return NO;
  }
  bool needed[6] = {};
  auto modes = csmGetDrawableBlendModes(model);
  for (int i = 0; i < csmGetDrawableCount(model); i++) {
    needed[modes[i] > 2 ? 4 : modes[i]] = true;
    needed[3] |= csmGetDrawableMaskCounts(model)[i] > 0;
  }
  needed[5] = csmGetOffscreenCount(model) > 0;
  for (int i = 0; i < csmGetOffscreenCount(model); i++)
    needed[3] |= csmGetOffscreenMaskCounts(model)[i] > 0;
  for (int k = 0; k < 6; k++) {
    if (!needed[k])
      continue;
    auto d = [MTLRenderPipelineDescriptor new];
    d.vertexFunction =
        [lib newFunctionWithName:(k == 5 ? @"compositeVertex" : @"mesh")];
    d.fragmentFunction = [lib newFunctionWithName:(k == 3   ? @"cover"
                                                   : k >= 4 ? @"advanced"
                                                            : @"paint")];
    if (!portable && !side)
      d.colorAttachments[1].pixelFormat = MTLPixelFormatRG32Float;
    if (!portable && !side && k != 3)
      d.colorAttachments[1].writeMask = MTLColorWriteMaskNone;
    auto c = d.colorAttachments[0];
    c.pixelFormat = MTLPixelFormatBGRA8Unorm;
    FKBlendState(c, k);
    if (k == 3) {
      if (portable || side)
        c.pixelFormat = high ? MTLPixelFormatR16Float : MTLPixelFormatR8Unorm;
      else
        c.writeMask = MTLColorWriteMaskNone;
    }
    candidate[k] = [dev newRenderPipelineStateWithDescriptor:d error:&err];
    if (!candidate[k]) {
      NSLog(@"%@", err);
      return NO;
    }
  }

  for (int i = 0; i < 6; i++)
    pipe[i] = candidate[i];
  _usedOfflineShaders = offline;
  atlasSide = int(side);
  atlasColumns = int(columns);
  highPrecision = high;
  [self releaseTargets];
  return YES;
}
- (id<MTLTexture>)maskAtlas {
  return atlasSide ? coverage : nil;
}
- (CGRect)maskCell:(NSInteger)i {
  if (!atlasSide || i < 0 || i >= cells.size() || cells[i] < 0)
    return CGRectZero;
  int rows = int((representatives.size() + atlasColumns - 1) / atlasColumns);
  int w = atlasSide / atlasColumns, h = atlasSide / rows;
  return CGRectMake(cells[i] % atlasColumns * w, cells[i] / atlasColumns * h, w,
                    h);
}
- (void)releaseTargets {
  coverage = nil;
  background = nil;
  [layers removeAllObjects];
}
- (NSArray<NSNumber *> *)keys:(NSInteger)i {
  if (i < 0 || i >= csmGetParameterCount(model))
    return @[];
  auto keys = csmGetParameterKeyValues(model)[i];
  auto array = [NSMutableArray new];
  for (int j = 0; j < csmGetParameterKeyCounts(model)[i]; ++j)
    [array addObject:@(keys[j])];
  return array;
}
- (void)setRepeat:(NSInteger)i mode:(NSInteger)mode {
  if (i >= 0 && i < repeats.size())
    repeats[i] = int(mode);
}
- (void)setStyle:(NSInteger)i
        multiply:(vector_float3)m
          screen:(vector_float3)s
            cull:(NSInteger)c {
  if (i >= 0 && i < styles.size())
    styles[i] = {m, s, int(c)};
}
- (void)setAnisotropy:(NSInteger)value {
  _anisotropy = std::clamp<NSInteger>(value, 1, 16);
  auto d = [MTLSamplerDescriptor new];
  d.minFilter = d.magFilter = MTLSamplerMinMagFilterLinear;
  d.sAddressMode = d.tAddressMode = MTLSamplerAddressModeClampToEdge;
  if (_anisotropy > 1)
    d.mipFilter = MTLSamplerMipFilterLinear;
  d.maxAnisotropy = _anisotropy;
  filter = [device newSamplerStateWithDescriptor:d];
}
- (NSArray<NSNumber *> *)descendants:(NSInteger)part {
  auto result = [NSMutableArray new];
  auto parent = csmGetPartParentPartIndices(model);
  auto owners = csmGetOffscreenOwnerIndices(model);
  auto mesh = csmGetDrawableParentPartIndices(model);
  int n = csmGetDrawableCount(model);
  for (int i = 0; i < n + _offscreenCount; i++) {
    for (int j = i < n ? mesh[i] : owners[i - n]; j >= 0; j = parent[j]) {
      if (j == part) {
        [result addObject:@(i)];
        break;
      }
    }
  }
  return result;
}
- (vector_float3)limits:(NSInteger)i {
  if (i < 0 || i >= csmGetParameterCount(model))
    return {};
  return {csmGetParameterMinimumValues(model)[i],
          csmGetParameterDefaultValues(model)[i],
          csmGetParameterMaximumValues(model)[i]};
}
- (void)setParameter:(NSInteger)i value:(float)value {
  // Direct assignments must not round-trip through a weighted difference.
  [self blendMotion:i value:value weight:-1];
}
- (void)blendMotion:(NSInteger)i value:(float)value weight:(float)weight {
  if (i < 0 || i >= csmGetParameterCount(model) || !std::isfinite(value))
    return;
  float lo = csmGetParameterMinimumValues(model)[i],
        hi = csmGetParameterMaximumValues(model)[i];
  bool wrap = [self repeating:i];
  if (wrap && hi > lo) {
    if (value > hi)
      value = lo + fmodf(value - hi, hi - lo);
    else if (value < lo)
      value = hi - fmodf(lo - value, hi - lo);
  }
  float &stored = csmGetParameterValues(model)[i];
  if (weight >= 0)
    value = fmaf(value - stored, weight, stored);
  if (std::isfinite(value))
    stored = std::clamp(value, lo, hi);
}
- (NSData *)parameterSnapshot {
  return [NSData dataWithBytes:csmGetParameterValues(model)
                        length:csmGetParameterCount(model) * sizeof(float)];
}
- (void)restoreSnapshot:(NSData *)data {
  if (data.length == csmGetParameterCount(model) * sizeof(float))
    memcpy(csmGetParameterValues(model), data.bytes, data.length);
}
- (float)parameter:(NSInteger)i {
  return i >= 0 && i < csmGetParameterCount(model)
             ? csmGetParameterValues(model)[i]
             : 0;
}
- (void)setPart:(NSInteger)i opacity:(float)value {
  if (i >= 0 && i < csmGetPartCount(model) && std::isfinite(value))
    csmGetPartOpacities(model)[i] = std::clamp(value, 0.f, 1.f);
}
- (float)part:(NSInteger)i {
  return i >= 0 && i < csmGetPartCount(model) ? csmGetPartOpacities(model)[i]
                                              : 0;
}
- (BOOL)hit:(NSString *)drawable point:(CGPoint)p {
  for (int i = 0; i < csmGetDrawableCount(model); ++i) {
    if (strcmp(csmGetDrawableIds(model)[i], drawable.UTF8String))
      continue;
    auto positions = csmGetDrawableVertexPositions(model)[i];
    auto triangles = csmGetDrawableIndices(model)[i];
    auto cross = [&](int a, int b) {
      auto x = positions[triangles[a]], y = positions[triangles[b]];
      return (y.X - x.X) * (p.y - x.Y) - (y.Y - x.Y) * (p.x - x.X);
    };
    for (int j = 0; j + 2 < csmGetDrawableIndexCounts(model)[i]; j += 3) {
      double a = cross(j, j + 1), b = cross(j + 1, j + 2), c = cross(j + 2, j);
      if (fabs(a + b + c) > 1e-12 &&
          ((a >= 0 && b >= 0 && c >= 0) || (a <= 0 && b <= 0 && c <= 0)))
        return YES;
    }
  }
  return NO;
}
- (id<MTLCommandBuffer>)render:(MTLRenderPassDescriptor *)pass
                      drawable:(id<CAMetalDrawable>)drawable
                      deadline:(double)deadline {
  auto output = pass.colorAttachments[0].texture;
  if (!output || output.pixelFormat != MTLPixelFormatBGRA8Unorm ||
      output.sampleCount != 1)
    return nil;
  CGRect rect = CGRectIsEmpty(_viewport)
                    ? CGRectMake(0, 0, output.width, output.height)
                    : _viewport;
  if (!CGRectContainsRect(CGRectMake(0, 0, output.width, output.height), rect))
    return nil;
  MTLViewport vp = {
      rect.origin.x, rect.origin.y, rect.size.width, rect.size.height, 0, 1};
  if (dispatch_semaphore_wait(fence, DISPATCH_TIME_NOW))
    return nil;
  csmResetDrawableDynamicFlags(model);
  csmUpdateModel(model);
  auto dynamic = csmGetDrawableDynamicFlags(model);
  bool reorder = frame == 0;
  for (int i = 0; i < dirty.size(); i++) {
    if (dynamic[i] & csmVertexPositionsDidChange)
      dirty[i] = 7;
    reorder |= (dynamic[i] & csmRenderOrderDidChange) != 0;
  }
  auto orders = csmGetRenderOrders(model);

  const int n = csmGetDrawableCount(model), root = csmGetOffscreenCount(model);
  if (root) {
    std::fill(activeGroups.begin(), activeGroups.end(), 0);
    auto op = csmGetDrawableOpacities(model);
    auto layerOpacity = csmGetOffscreenOpacities(model);
    for (int i = 0; i < n; i++) {
      if (!frame || dynamic[i] & csmVertexPositionsDidChange)
        limitsXY[i].x = INFINITY;
      if (!(dynamic[i] & csmIsVisible) || op[i] <= 0 || io[i] == io[i + 1])
        continue;
      int g = parents[i];
      while (g != root && !activeGroups[g] && layerOpacity[g] > 0) {
        activeGroups[g] = 1;
        g = parents[n + g];
      }
    }
  }
  if (root || reorder) {
    for (int i = 0; i < order.size(); ++i)
      order[orders[i]] = i;
    if (root) {
      for (auto &list : groups)
        list.clear();
      for (int i : order)
        groups[parents[i]].push_back(i);
    }
  }
  auto cmd = [queue commandBuffer];
  // Tile-local (group, alpha) keeps soft mask edges without a pass per group.
  auto target = pass.colorAttachments[0].texture;
  const auto mw = atlasSide ?: target.width, mh = atlasSide ?: target.height;
  if (background &&
      (background.width != target.width || background.height != target.height))
    background = nil;
  if (layers.count &&
      (layers[0].width != target.width || layers[0].height != target.height))
    [layers removeAllObjects];
  if (coverage.width != mw || coverage.height != mh) {
    auto d = [MTLTextureDescriptor
        texture2DDescriptorWithPixelFormat:(atlasSide
                                                ? (highPrecision
                                                       ? MTLPixelFormatR16Float
                                                       : MTLPixelFormatR8Unorm)
                                            : portable
                                                ? MTLPixelFormatR8Unorm
                                                : MTLPixelFormatRG32Float)
                                     width:mw
                                    height:mh
                                 mipmapped:NO];
    d.usage = MTLTextureUsageRenderTarget;
    d.storageMode = portable ? MTLStorageModePrivate : MTLStorageModeMemoryless;
    if (atlasSide || portable) {
      if (atlasSide)
        d.storageMode = MTLStorageModeShared;
      d.usage = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead;
      background = nil;
    }
    coverage = [device newTextureWithDescriptor:d];
    [layers removeAllObjects];
  }
  if (!portable && !atlasSide) {
    pass.colorAttachments[1].texture = coverage;
    pass.colorAttachments[1].loadAction = MTLLoadActionClear;
    pass.colorAttachments[1].storeAction = MTLStoreActionDontCare;
  }
  id<MTLRenderCommandEncoder> enc;
  unsigned slot = frame++ % 3;
  auto vb = vertices[slot];
  unsigned bit = 1u << slot;
  csmVector2 size, origin;
  float unit;
  csmReadCanvasInfo(model, &size, &origin, &unit);
  float scale = _zoom;
  float sy = 2 * unit / size.Y * scale;
  transform = _customProjection ? _projection : matrix_identity_float4x4;
  if (!_customProjection) {
    transform.columns[0].x = sy * float(vp.height / vp.width);
    transform.columns[1].y = sy;
    transform.columns[3].xy = vector_float2{float(_offset.x), float(_offset.y)};
  }

  auto textureIds = csmGetDrawableTextureIndices(model);
  auto pos = csmGetDrawableVertexPositions(model);
  auto flags = csmGetDrawableConstantFlags(model);
  auto opacity = csmGetDrawableOpacities(model);
  auto destination = static_cast<char *>(vb.contents);
  // Mesh buffers are shared across draws. Only offsets change.
  int boundTexture = -1, boundPipeline = -1;
  auto mul = csmGetDrawableMultiplyColors(model);
  auto screen = csmGetDrawableScreenColors(model);
  struct Params {
    vector_float4 mul, screen, data;
  };
  Params previous = {};
  previous.data.x = -1;
  int ref = 0, resident = -1, cull = -1;
  auto begin = [&](MTLRenderPassDescriptor *p) {
    enc = [cmd renderCommandEncoderWithDescriptor:p];
    if (!atlasSide || p.colorAttachments[0].texture != coverage)
      [enc setViewport:vp];
    [enc setFrontFacingWinding:MTLWindingCounterClockwise];
    [enc setVertexBytes:&transform length:sizeof(transform) atIndex:2];
    [enc setFragmentSamplerState:filter atIndex:0];
    [enc setVertexBuffer:vb offset:0 atIndex:0];
    [enc setVertexBuffer:uv offset:0 atIndex:1];
    if ((atlasSide || portable) && p.colorAttachments[0].texture != coverage)
      [enc setFragmentTexture:coverage atIndex:1];
    boundTexture = boundPipeline = cull = resident = -1;
    previous.data.x = -1;
  };
  auto useCell = [&](int i) {
    CGRect cell = [self maskCell:i];
    vector_float4 v = {float(cell.origin.x), float(cell.origin.y),
                       float(cell.size.width / target.width),
                       float(cell.size.height / target.height)};
    [enc setFragmentBytes:&v length:sizeof(v) atIndex:1];
  };
  auto blends = csmGetDrawableBlendModes(model);
  auto draw = [&](int i, bool mask) {
    if (io[i] == io[i + 1])
      return;
    const int length = vo[i + 1] - vo[i];
    if (dirty[i] & bit) {
      memcpy(destination + vo[i], pos[i], length);
      dirty[i] &= ~bit;
    }
    if (boundTexture != textureIds[i]) {
      boundTexture = textureIds[i];
      [enc setFragmentTexture:images[boundTexture] atIndex:0];
    }
    int pipeline = mask ? 3 : blends[i] > 2 ? 4 : blends[i];
    if (boundPipeline != pipeline) {
      boundPipeline = pipeline;
      [enc setRenderPipelineState:pipe[pipeline]];
    }

    int mode =
        (flags[i] & csmIsDoubleSided) ? MTLCullModeNone : MTLCullModeBack;
    auto &style = styles[i];
    if (style.cull >= 0)
      mode = style.cull ? MTLCullModeBack : MTLCullModeNone;
    if (_globalCull >= 0)
      mode = _globalCull ? MTLCullModeBack : MTLCullModeNone;
    if (mode != cull) {
      [enc setCullMode:(MTLCullMode)mode];
      cull = mode;
    }
    Params a = {
        {mul[i].X, mul[i].Y, mul[i].Z, float(_premultipliedInput)},
        {screen[i].X, screen[i].Y, screen[i].Z, 0},
        {opacity[i] * _opacity, float(mask || maskGroup[i] >= 0 ? ref : 0),
         float(!mask && maskGroup[i] >= 0 && (flags[i] & csmIsInvertedMask)),
         float(blends[i])}};
    if (style.multiply.x >= 0)
      a.mul.xyz = style.multiply;
    if (style.screen.x >= 0)
      a.screen.xyz = style.screen;
    if (simd_any(_tintColor != vector_float3{1, 1, 1})) {
      auto screenColor = a.screen.xyz;
      a.screen.xyz *= _tintColor;
      a.mul.xyz *=
          _tintColor * (1 - screenColor) /
          simd_max(1 - a.screen.xyz, vector_float3{1e-7f, 1e-7f, 1e-7f});
    }
    if (memcmp(&previous, &a, sizeof(a))) {
      [enc setFragmentBytes:&a length:sizeof(a) atIndex:0];
      previous = a;
    }
    if (atlasSide && !mask)
      useCell(i);
    [enc drawIndexedPrimitives:MTLPrimitiveTypeTriangle
                    indexCount:(io[i + 1] - io[i]) / 2
                     indexType:MTLIndexTypeUInt16
                   indexBuffer:indices
             indexBufferOffset:io[i]
                 instanceCount:1
                    baseVertex:vo[i] / 8
                  baseInstance:0];
  };
  auto counts = csmGetDrawableMaskCounts(model);
  auto masks = csmGetDrawableMasks(model);
  if (atlasSide && coverage && cmd) {
    auto mp = [MTLRenderPassDescriptor renderPassDescriptor];
    auto a = mp.colorAttachments[0];
    a.texture = coverage;
    a.loadAction = MTLLoadActionClear;
    a.storeAction = MTLStoreActionStore;
    begin(mp);
    ref = 1;
    for (int i : representatives) {
      auto cell = [self maskCell:i];
      double x = cell.size.width / target.width,
             y = cell.size.height / target.height;
      [enc setViewport:MTLViewport{cell.origin.x + vp.originX * x,
                                   cell.origin.y + vp.originY * y, vp.width * x,
                                   vp.height * y, 0, 1}];
      int count = i < n ? counts[i] : csmGetOffscreenMaskCounts(model)[i - n];
      auto ids = i < n ? masks[i] : csmGetOffscreenMasks(model)[i - n];
      for (int j = 0; j < count; ++j)
        draw(ids[j], true);
    }
    [enc endEncoding];
  }
  // Transparent pixels outside a subtree leave the destination unchanged.
  // Affine auto-projection allows a conservative union in model coordinates.
  struct Bounds {
    vector_float2 lo = {INFINITY, INFINITY}, hi = {-INFINITY, -INFINITY};
    void include(vector_float2 p) {
      lo = simd_min(lo, p);
      hi = simd_max(hi, p);
    }
  };
  // Flatten each part subtree into a reusable texture at its nesting depth.
  auto renderGroup = [&](auto &&recurse, int group, int depth,
                         MTLRenderPassDescriptor *p, Bounds &extent) -> bool {
    begin(p);
    auto resume = [&] {
      auto a = p.colorAttachments[0];
      auto action = a.loadAction;
      a.loadAction = MTLLoadActionLoad;
      begin(p);
      a.loadAction = action;
    };
    auto maskPass = [&](int count, const int *ids) {
      if (portable) {
        [enc endEncoding];
        auto mp = [MTLRenderPassDescriptor renderPassDescriptor];
        mp.colorAttachments[0].texture = coverage;
        mp.colorAttachments[0].loadAction = MTLLoadActionClear;
        mp.colorAttachments[0].storeAction = MTLStoreActionStore;
        begin(mp);
      }
      ++ref;
      for (int j = 0; j < count; ++j)
        draw(ids[j], true);
      if (portable) {
        [enc endEncoding];
        resume();
      }
    };
    auto captureDestination = [&]() -> bool {
      [enc endEncoding];
      auto texture = p.colorAttachments[0].texture;
      if (!background) {
        auto d = [MTLTextureDescriptor
            texture2DDescriptorWithPixelFormat:target.pixelFormat
                                         width:target.width
                                        height:target.height
                                     mipmapped:NO];
        d.usage = MTLTextureUsageShaderRead;
        d.storageMode = MTLStorageModePrivate;
        background = [device newTextureWithDescriptor:d];
      }
      if (!background || texture.framebufferOnly)
        return false;
      auto copy = [cmd blitCommandEncoder];
      [copy copyFromTexture:texture toTexture:background];
      [copy endEncoding];
      resume();
      [enc setFragmentTexture:background atIndex:2];
      return true;
    };
    for (int i : root ? groups[group] : order) {
      if (i >= n) {
        int g = i - n;
        float alpha = csmGetOffscreenOpacities(model)[g];
        if (alpha <= 0 || !activeGroups[g])
          continue;
        [enc endEncoding];
        if (layers.count <= depth) {
          auto d = [MTLTextureDescriptor
              texture2DDescriptorWithPixelFormat:target.pixelFormat
                                           width:target.width
                                          height:target.height
                                       mipmapped:NO];
          d.storageMode = MTLStorageModePrivate;
          d.usage = MTLTextureUsageShaderRead | MTLTextureUsageRenderTarget;
          auto image = [device newTextureWithDescriptor:d];
          if (!image)
            return false;
          [layers addObject:image];
        }
        // The encoder snapshots the descriptor when it begins. Reuse it
        // across siblings and restore the parent before resuming its pass.
        auto attachment = p.colorAttachments[0];
        auto saved = attachment.texture;
        auto load = attachment.loadAction;
        auto clear = attachment.clearColor;
        attachment.texture = layers[depth];
        attachment.loadAction = MTLLoadActionClear;
        attachment.clearColor = MTLClearColorMake(0, 0, 0, 0);
        Bounds childBox;
        bool ok = recurse(recurse, g, depth + 1, p, childBox);
        attachment.texture = saved;
        attachment.loadAction = load;
        attachment.clearColor = clear;
        if (!ok)
          return false;
        resume();
        MTLScissorRect clip = {0, 0, target.width, target.height};
        if (!_customProjection) {
          if (childBox.lo.x > childBox.hi.x)
            continue;
          extent.include(childBox.lo);
          extent.include(childBox.hi);
          auto X = [&](float value) {
            return vp.originX + vp.width * .5 *
                                    (1 + transform.columns[3].x +
                                     value * transform.columns[0].x);
          };
          auto Y = [&](float value) {
            return vp.originY + vp.height * .5 *
                                    (1 - transform.columns[3].y -
                                     value * transform.columns[1].y);
          };
          double x = std::max(0., floor(X(childBox.lo.x)) - 2),
                 y = std::max(0., floor(Y(childBox.hi.y)) - 2);
          double r = std::min(double(target.width), ceil(X(childBox.hi.x)) + 2),
                 b = std::min(double(target.height),
                              ceil(Y(childBox.lo.y)) + 2);
          if (r <= x || b <= y)
            continue;
          clip = {NSUInteger(x), NSUInteger(y), NSUInteger(r - x),
                  NSUInteger(b - y)};
        }
        int maskCount = csmGetOffscreenMaskCounts(model)[g];
        if (maskCount && !atlasSide) {
          maskPass(maskCount, csmGetOffscreenMasks(model)[g]);
        }
        if (portable && !captureDestination())
          return false;
        auto m = csmGetOffscreenMultiplyColors(model)[g],
             s = csmGetOffscreenScreenColors(model)[g];
        bool inverted = maskCount && (csmGetOffscreenConstantFlags(model)[g] &
                                      csmIsInvertedMask);
        Params params = {{m.X, m.Y, m.Z, 1},
                         {s.X, s.Y, s.Z, 0},
                         {alpha, float(maskCount ? ref : 0), float(inverted),
                          float(csmGetOffscreenBlendModes(model)[g])}};
        auto &style = styles[i];
        if (style.multiply.x >= 0)
          params.mul.xyz = style.multiply;
        if (style.screen.x >= 0)
          params.screen.xyz = style.screen;
        bool back =
            _globalCull >= 0 ? _globalCull
            : style.cull >= 0
                ? style.cull
                : !(csmGetOffscreenConstantFlags(model)[g] & csmIsDoubleSided);
        [enc setViewport:MTLViewport{0, 0, double(target.width),
                                     double(target.height), 0, 1}];
        [enc setFrontFacingWinding:MTLWindingClockwise];
        [enc setCullMode:back ? MTLCullModeBack : MTLCullModeNone];
        if (atlasSide)
          useCell(i);
        [enc setScissorRect:clip];
        [enc setRenderPipelineState:pipe[5]];
        [enc setFragmentTexture:layers[depth] atIndex:0];
        [enc setFragmentBytes:&params length:sizeof(params) atIndex:0];
        [enc drawPrimitives:MTLPrimitiveTypeTriangle
                vertexStart:0
                vertexCount:3];
        [enc setScissorRect:MTLScissorRect{0, 0, target.width, target.height}];
        [enc setFrontFacingWinding:MTLWindingCounterClockwise];
        [enc setViewport:vp];
        boundPipeline = boundTexture = cull = resident = -1;
        previous.data.x = -1;
        continue;
      }

      if (opacity[i] <= 0 || !(dynamic[i] & csmIsVisible))
        continue;

      if (!atlasSide && counts[i] && resident != maskGroup[i]) {
        maskPass(counts[i], masks[i]);
        resident = maskGroup[i];
      }
      if (portable && blends[i] > 2 && !captureDestination())
        return false;
      if (depth && !_customProjection) {
        auto &box = limitsXY[i];
        if (box.x == INFINITY) {
          Bounds b;
          for (int j = 0; j < (vo[i + 1] - vo[i]) / 8; j++)
            b.include({pos[i][j].X, pos[i][j].Y});
          box.xy = b.lo;
          box.zw = b.hi;
        }
        extent.include(box.xy);
        extent.include(box.zw);
      }
      draw(i, false);
    }
    [enc endEncoding];
    return true;
  };
  Bounds scene;
  if (!coverage || !cmd || !renderGroup(renderGroup, root, 0, pass, scene)) {
    dispatch_semaphore_signal(fence);
    return nil;
  }
  auto sem = fence;
  [cmd addCompletedHandler:^(id<MTLCommandBuffer> b) {
    dispatch_semaphore_signal(sem);
  }];
  if (drawable) {
    if (deadline > CACurrentMediaTime())
      [cmd presentDrawable:drawable atTime:deadline];
    else
      [cmd presentDrawable:drawable];
  }
  [cmd commit];
  return cmd;
}
@end
