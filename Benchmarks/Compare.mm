#import "FKNative.h"
#include <CubismFramework.hpp>
#include <Model/CubismMoc.hpp>
#include <Model/CubismModel.hpp>
#include <Physics/CubismPhysics.hpp>
#include <Rendering/Metal/CubismOffscreenManager_Metal.hpp>
#include <Rendering/Metal/CubismRenderer_Metal.hpp>
#include <algorithm>
#include <chrono>
#include <cmath>
#include <mach/mach.h>
#include <thread>
#include <time.h>
#include <vector>
extern "C" void *FKCreateRig(FKRenderer *, id<MTLDevice>, NSData *, NSData *);
extern "C" void FKStepRig(void *, float);
extern "C" bool FKPlayClip(void *, NSData *);
extern "C" void FKDropRig(void *);
static double processTime() {
  timespec time{};
  clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &time);
  return time.tv_sec + time.tv_nsec * 1e-9;
}
static double memory(bool peak) {
  mach_task_basic_info_data_t info{};
  mach_msg_type_number_t n = MACH_TASK_BASIC_INFO_COUNT;
  if (task_info(mach_task_self(), MACH_TASK_BASIC_INFO, (task_info_t)&info,
                &n) != KERN_SUCCESS)
    abort();
  return (peak ? info.resident_size_max : info.resident_size) / 1048576.;
}

using namespace Live2D::Cubism::Framework;
using namespace Live2D::Cubism::Framework::Rendering;
struct Allocator : ICubismAllocator {
  void *Allocate(csmSizeType n) override { return malloc(n); }
  void Deallocate(void *p) override { free(p); }
  void *AllocateAligned(csmSizeType n, csmUint32 a) override {
    void *p = nullptr;
    return posix_memalign(&p, std::max<size_t>(a, 8), n) ? nullptr : p;
  }
  void DeallocateAligned(void *p) override { free(p); }
};
#include "MotionOracle.h"
int main(int argc, char **argv) {
  @autoreleasepool {
    if (argc != 2)
      return 2;
    const double launch = CACurrentMediaTime();
    const char *engine = getenv("FK_ENGINE");
    bool isolated = engine != nullptr;
    const double fps = getenv("FK_120HZ") ? 120 : 60;
    const float step = 1.f / fps;
    bool useNative = !engine || !strcmp(engine, "native");
    bool useOfficial = !engine || !strcmp(engine, "official");
    if (!useNative && !useOfficial)
      return 2;
    auto dev = MTLCreateSystemDefaultDevice();
    id<MTLCommandQueue> queue = useOfficial ? [dev newCommandQueue] : nil;
    Allocator allocator;
    if (useOfficial) {
      CubismFramework::StartUp(&allocator);
      CubismFramework::Initialize();
      CubismRenderer_Metal::SetConstantSettings(dev);
    }
    NSURL *url = [NSURL fileURLWithPath:@(argv[1])];
    NSDictionary *files = [NSJSONSerialization
        JSONObjectWithData:[NSData dataWithContentsOfURL:url]
                   options:0
                     error:nil][@"FileReferences"];
    auto base = url.URLByDeletingLastPathComponent;
    auto data = [NSData
        dataWithContentsOfURL:[base URLByAppendingPathComponent:files[@"Moc"]]];
    auto moc = useOfficial ? CubismMoc::Create((const csmByte *)data.bytes,
                                               int(data.length), true)
                           : nullptr;
    if (useOfficial && !moc)
      return 3;
    auto model = moc ? moc->CreateModel() : nullptr;
    if (const char *path = getenv("FK_ASSETS")) {
      if (!model)
        return 14;
      int status = traceAssets(model, url, @(path));
      moc->DeleteModel(model);
      CubismMoc::Delete(moc);
      CubismFramework::Dispose();
      CubismFramework::CleanUp();
      return status;
    }
    if (const char *path = getenv("FK_MOTIONS")) {
      if (!model)
        return 14;
      int status = traceMotions(model, @(path));
      if (!status)
        status = traceTransitions(model, @(path));
      moc->DeleteModel(model);
      CubismMoc::Delete(moc);
      CubismFramework::Dispose();
      CubismFramework::CleanUp();
      return status;
    }
    if (const char *dst = getenv("FK_TRACE")) {
      if (!model || !files[@"Physics"])
        return 8;
      auto bytes =
          [NSData dataWithContentsOfURL:
                      [base URLByAppendingPathComponent:files[@"Physics"]]];
      auto physics = CubismPhysics::Create((const csmByte *)bytes.bytes,
                                           int(bytes.length));
      if (!physics)
        return 9;
      bool cold = getenv("FK_COLD") != nullptr;
      if (cold) {
        auto options = physics->GetOptions();
        options.Wind.X = 0.08f;
        options.Wind.Y = -0.03f;
        options.Gravity.X = 0.13f;
        physics->SetOptions(options);
      }
      FILE *file = fopen(dst, "wb");
      if (!file)
        return 10;
      int count = model->GetParameterCount();
      std::vector<float> values(count);
      for (int frame = 0; frame <= 360; frame++) {
        float dt = frame < 121   ? 1.f / 60
                   : frame < 241 ? 1.f / 120
                                 : (frame % 2 ? 1.f / 24 : 1.f / 90);
        if (cold && frame == 99)
          dt = 0;
        if (cold && frame == 177)
          dt = 5.1f;
        if (cold && frame == 300)
          dt = .28f;
        fwrite(&dt, 4, 1, file);
        for (int i = 0; i < count; i++) {
          float lo = model->GetParameterMinimumValue(i),
                hi = model->GetParameterMaximumValue(i);
          values[i] =
              lo + (hi - lo) * (.5f + .3f * sinf(frame * .039f + i * .31f));
          model->SetParameterValue(i, values[i]);
        }
        fwrite(values.data(), 4, count, file);
        if (!frame && !cold)
          physics->Stabilization(model);
        else
          physics->Evaluate(model, dt);
        for (int i = 0; i < count; i++)
          values[i] = model->GetParameterValue(i);
        fwrite(values.data(), 4, count, file);
      }
      fclose(file);
      CubismPhysics::Delete(physics);
      moc->DeleteModel(model);
      CubismMoc::Delete(moc);
      CubismFramework::Dispose();
      CubismFramework::CleanUp();
      return 0;
    }
    const int w = 1160, h = 1052;
    auto official =
        useOfficial
            ? static_cast<CubismRenderer_Metal *>(CubismRenderer::Create(w, h))
            : nullptr;
    if (official) {
      official->Initialize(model);
      official->IsPremultipliedAlpha(false);
    }
    auto textures = [NSMutableArray new];
    auto loader = [[MTKTextureLoader alloc] initWithDevice:dev];
    for (NSString *file in files[@"Textures"]) {
      auto tex = [loader
          newTextureWithContentsOfURL:[base URLByAppendingPathComponent:file]
                              options:@{
                                MTKTextureLoaderOptionSRGB : @NO
                              }
                                error:nil];
      if (official)
        official->BindTexture(int(textures.count), tex);
      [textures addObject:tex];
    }
    FKRenderer *native = useNative
                             ? [[FKRenderer alloc] initWithDevice:dev
                                                              moc:data
                                                         textures:textures]
                             : nil;
    if (useNative && !native)
      return 4;
    CubismPhysics *dynamics = nullptr;
    void *driver = nullptr;
    if (isolated && getenv("FK_DYNAMICS")) {
      auto bytes =
          [NSData dataWithContentsOfURL:
                      [base URLByAppendingPathComponent:files[@"Physics"]]];
      if (useOfficial) {
        dynamics = CubismPhysics::Create((const csmByte *)bytes.bytes,
                                         int(bytes.length));
        if (!dynamics)
          return 11;
        dynamics->Stabilization(model);
      } else {
        driver =
            FKCreateRig(native, dev, [NSData dataWithContentsOfURL:url], bytes);
        if (!driver)
          return 12;
      }
    }
    CubismMotion *playback = nullptr;
    CubismMotionQueueEntry *entry = nullptr;
    float now = 0;
    bool playingClip = getenv("FK_CLIP") != nullptr;
    if (isolated && getenv("FK_CLIP")) {
      if (!driver && !dynamics)
        return 25;
      NSDictionary *groups = files[@"Motions"];
      NSString *group =
          [[groups allKeys] sortedArrayUsingSelector:@selector(compare:)]
              .firstObject;
      NSString *file = groups[group][0][@"File"];
      auto bytes = [NSData
          dataWithContentsOfURL:[base URLByAppendingPathComponent:file]];
      if (useNative) {
        if (!FKPlayClip(driver, bytes))
          return 26;
      } else {
        playback =
            CubismMotion::Create((const csmByte *)bytes.bytes, bytes.length);
        if (!playback)
          return 27;
        playback->SetLoop(true);
        entry = new CubismMotionQueueEntry();
        csmVector<CubismIdHandle> blink, lip;
        NSDictionary *root = [NSJSONSerialization
            JSONObjectWithData:[NSData dataWithContentsOfURL:url]
                       options:0
                         error:nil];
        for (NSDictionary *g in root[@"Groups"])
          for (NSString *name in g[@"Ids"]) {
            auto key = CubismFramework::GetIdManager()->GetId(name.UTF8String);
            if ([g[@"Name"] isEqual:@"EyeBlink"])
              blink.PushBack(key);
            if ([g[@"Name"] isEqual:@"LipSync"])
              lip.PushBack(key);
          }
        playback->SetEffectIds(blink, lip);
        model->SaveParameters();
      }
    }
    if (native && getenv("FK_REQUIRE_OFFLINE") && !native.usedOfflineShaders)
      return 13;
    int angle = 0;
    if (native && [native.parameters containsObject:@"ParamAngleX"])
      angle = int([native.parameters indexOfObject:@"ParamAngleX"]);
    if (model)
      for (int i = 0; i < model->GetParameterCount(); ++i)
        if (!strcmp(
                Live2D::Cubism::Core::csmGetParameterIds(model->GetModel())[i],
                "ParamAngleX"))
          angle = i;
    auto limits = native
                      ? [native limits:angle]
                      : vector_float3{model->GetParameterMinimumValue(angle), 0,
                                      model->GetParameterMaximumValue(angle)};
    float lo = limits.x, hi = limits.z;
    CubismMatrix44 matrix;
    if (model) {
      float scale = 2 / model->GetCanvasHeight();
      matrix.Scale(scale * h / w, scale);
      official->SetMvpMatrix(&matrix);
    }
    auto texture = [&](MTLPixelFormat format, MTLStorageMode storage) {
      auto d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:format
                                                                  width:w
                                                                 height:h
                                                              mipmapped:NO];
      d.usage = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead;
      d.storageMode = storage;
      return [dev newTextureWithDescriptor:d];
    };
    id<MTLTexture> depth =
        official ? texture(MTLPixelFormatDepth32Float, MTLStorageModePrivate)
                 : nil;
    auto target = texture(MTLPixelFormatBGRA8Unorm, MTLStorageModeShared);
    std::vector<unsigned char> pixels[2];

    double first = 0, begin = 0, process = 0;
    int late = 0;
    for (int mode : isolated ? std::vector<int>{int(useNative)}
                             : std::vector<int>{0, 1, 1, 0})
      @autoreleasepool {
        auto pass = [MTLRenderPassDescriptor renderPassDescriptor];
        auto c = pass.colorAttachments[0];
        c.texture = target;
        c.storeAction = MTLStoreActionStore;
        if (!mode) {
          pass.depthAttachment.texture = depth;
          pass.depthAttachment.loadAction = MTLLoadActionClear;
        }
        std::vector<double> cpu, gpu, wall;
        if (!isolated)
          pixels[mode].resize(3 * w * h * 4);
        for (int i = -30; i < 300; i++)
          @autoreleasepool {
            if (isolated && i == 0) {
              begin = CACurrentMediaTime();
              process = processTime();
            }
            float value = (hi + lo) * 0.5f + (hi - lo) * 0.25f * sinf(i * .04f);
            c.loadAction = MTLLoadActionClear;
            c.clearColor = MTLClearColorMake(0, 0, 0, 0);
            double start = CACurrentMediaTime();
            id<MTLCommandBuffer> cmd;
            if (mode) {
              [native setParameter:angle value:value];
              if (driver)
                FKStepRig(driver, (i == -30 && playingClip) ? 0 : step);
              cmd = [native render:pass drawable:nil deadline:0];
            } else {
              model->SetParameterValue(angle, value);
              if (playback) {
                model->LoadParameters();
                playback->UpdateParameters(model, entry, now);
                official->SetModelColor(1, 1, 1, model->GetModelOpacity());
                now += step;
              }
              if (dynamics)
                dynamics->Evaluate(model, i == -30 && playback ? 0 : step);
              model->Update();
              cmd = [queue commandBuffer];
              official->StartFrame(cmd, pass);
              official->DrawModel();
              CubismDeviceInfo_Metal::GetDeviceInfo(dev)
                  ->GetOffscreenManager()
                  ->EndFrameProcess();
              [cmd commit];
            }
            double encoded = CACurrentMediaTime();
            [cmd waitUntilCompleted];
            if (cmd.status != MTLCommandBufferStatusCompleted) {
              NSLog(@"%@", cmd.error);
              return 6;
            }
            if (isolated) {
              if (i == -30)
                first = (CACurrentMediaTime() - launch) * 1000;
              if (i >= 0) {
                double wait = begin + (i + 1) / fps - CACurrentMediaTime();
                if (wait > 0)
                  std::this_thread::sleep_for(
                      std::chrono::duration<double>(wait));
                else
                  late++;
              }
              continue;
            }
            if (i >= 0) {
              cpu.push_back((encoded - start) * 1e6);
              wall.push_back((CACurrentMediaTime() - start) * 1e6);
              gpu.push_back((cmd.GPUEndTime - cmd.GPUStartTime) * 1e6);
              if (i % 100 == 99) {
                auto ptr = pixels[mode].data() + i / 100 * w * h * 4;
                [target getBytes:ptr
                     bytesPerRow:w * 4
                      fromRegion:MTLRegionMake2D(0, 0, w, h)
                     mipmapLevel:0];
                if (std::count(ptr, ptr + w * h * 4, 0) == w * h * 4)
                  return 7;
              }
            }
          }

        if (isolated) {
          double elapsed = CACurrentMediaTime() - begin;
          printf("RESOURCE %s first_ms=%.2f cpu_pct=%.2f rss_mib=%.2f "
                 "peak_mib=%.2f fps=%.2f late=%d\n",
                 engine, first, 100 * (processTime() - process) / elapsed,
                 memory(false), memory(true), 300 / elapsed, late);
          break;
        }
        printf("%s", mode ? "FacetKit" : "Cubism");
        for (auto &samples : {&cpu, &gpu, &wall}) {
          std::sort(samples->begin(), samples->end());
          printf(" %.2f/%.2f", (*samples)[150], (*samples)[284]);
        }
        puts("");
        fflush(stdout);
      }
    if (!isolated) {
      double err = 0;
      int changed = 0;
      for (size_t i = 0; i < pixels[0].size(); i++) {
        auto diff = abs(int(pixels[0][i]) - pixels[1][i]);
        err += diff;
        if (diff > 8)
          changed++;
      }
      printf("MAE %.4f above8 %.4f%%\n", err / pixels[0].size(),
             100. * changed / pixels[0].size());
    }
    if (driver)
      FKDropRig(driver);
    if (playback) {
      delete entry;
      ACubismMotion::Delete(playback);
    }
    if (dynamics)
      CubismPhysics::Delete(dynamics);
    if (official) {
      CubismRenderer::Delete(official);
      moc->DeleteModel(model);
      CubismMoc::Delete(moc);
      CubismDeviceInfo_Metal::ReleaseAllDeviceInfo();
      CubismFramework::Dispose();
      CubismFramework::CleanUp();
    }
  }
}
