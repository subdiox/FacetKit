#include <Id/CubismIdManager.hpp>
#include <Motion/CubismMotion.hpp>
#include <Motion/CubismMotionJson.hpp>
#include <Motion/CubismMotionQueueEntry.hpp>
static int traceMotions(CubismModel *model, NSString *folder) {
  auto read = [&](NSString *file) {
    return [NSData
        dataWithContentsOfFile:[folder stringByAppendingPathComponent:file]];
  };
  NSArray *cases = [NSJSONSerialization JSONObjectWithData:read(@"cases.json")
                                                   options:0
                                                     error:nil];
  auto key = CubismFramework::GetIdManager()->GetId("ParamAngleX");
  auto result = [NSMutableArray new];
  for (NSDictionary *item in cases) {
    NSData *json =
        read([item[@"name"] stringByAppendingString:@".motion3.json"]);
    auto clip = CubismMotion::Create((const csmByte *)json.bytes, json.length);
    if (!clip)
      return 15;
    int mode = [item[@"mode"] intValue];
    clip->SetMotionBehavior(mode == 1 ? CubismMotion::MotionBehavior_V1
                                      : CubismMotion::MotionBehavior_V2);
    clip->SetLoop(mode != 0);
    clip->SetLoopFadeIn([item[@"fadeLoop"] boolValue]);
    clip->SetOffsetTime([item[@"offset"] floatValue]);
    CubismMotionQueueEntry entry;
    auto frames = [NSMutableArray new];
    float previous = 0;
    for (NSNumber *time in item[@"times"]) {
      float now = time.floatValue;
      model->SetParameterValue(key, 2.f);
      clip->UpdateParameters(model, &entry, now);
      auto fired = [NSMutableArray new];
      auto &events = clip->GetFiredEvent(previous - entry.GetStartTime(),
                                         now - entry.GetStartTime());
      for (int i = 0; i < events.GetSize(); i++)
        [fired addObject:@(events[i]->GetRawString())];
      [frames addObject:@{
        @"t" : time,
        @"angle" : @(model->GetParameterValue(key)),
        @"opacity" : @(model->GetModelOpacity()),
        @"ended" : @(bool(entry.IsFinished())),
        @"events" : fired
      }];
      previous = now;
      if (entry.IsFinished())
        break;
    }
    NSMutableDictionary *record = [item mutableCopy];
    record[@"frames"] = frames;
    [result addObject:record];
    ACubismMotion::Delete(clip);
  }
  auto output = [NSJSONSerialization dataWithJSONObject:result
                                                options:0
                                                  error:nil];
  return result.count == 168 &&
                 [output writeToFile:[folder stringByAppendingPathComponent:
                                                 @"expected.json"]
                          atomically:YES]
             ? 0
             : 16;
}

#include <Motion/CubismExpressionMotion.hpp>
#include <Motion/CubismExpressionMotionManager.hpp>
#include <Motion/CubismMotionManager.hpp>
#include <set>
static int traceAssets(CubismModel *model, NSURL *url, NSString *dir) {
  NSDictionary *manifest =
      [NSJSONSerialization JSONObjectWithData:[NSData dataWithContentsOfURL:url]
                                      options:0
                                        error:nil];
  auto folder = [dir stringByAppendingPathComponent:url.lastPathComponent];
  [[NSFileManager defaultManager] createDirectoryAtPath:folder
                            withIntermediateDirectories:YES
                                             attributes:nil
                                                  error:nil];
  NSDictionary *groups = manifest[@"FileReferences"][@"Motions"];
  csmVector<CubismIdHandle> blink, lip;
  for (NSDictionary *group in manifest[@"Groups"]) {
    for (NSString *name in group[@"Ids"]) {
      auto key = CubismFramework::GetIdManager()->GetId(name.UTF8String);
      if ([group[@"Name"] isEqual:@"EyeBlink"])
        blink.PushBack(key);
      if ([group[@"Name"] isEqual:@"LipSync"])
        lip.PushBack(key);
    }
  }
  int index = 0;
  for (NSString *group in
       [[groups allKeys] sortedArrayUsingSelector:@selector(compare:)])
    for (NSDictionary *entry in groups[group])
      @autoreleasepool {
        auto bytes =
            [NSData dataWithContentsOfURL:
                        [[url URLByDeletingLastPathComponent]
                            URLByAppendingPathComponent:entry[@"File"]]];
        auto clip =
            CubismMotion::Create((const csmByte *)bytes.bytes, bytes.length);
        if (!clip)
          return 21;
        clip->SetEffectIds(blink, lip);
        if (entry[@"FadeInTime"] && [entry[@"FadeInTime"] floatValue] >= 0)
          clip->SetFadeInTime([entry[@"FadeInTime"] floatValue]);
        if (entry[@"FadeOutTime"] && [entry[@"FadeOutTime"] floatValue] >= 0)
          clip->SetFadeOutTime([entry[@"FadeOutTime"] floatValue]);
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:bytes
                                                             options:0
                                                               error:nil];
        clip->SetLoop(false);
        float duration = clip->GetDuration();
        std::set<float> times = {0, duration};
        auto add = [&](float t) {
          for (float v : {nextafterf(t, -INFINITY), t, nextafterf(t, INFINITY)})
            if (v > 0 && v < duration)
              times.insert(v);
        };
        add(clip->GetFadeInTime());
        add(duration - clip->GetFadeOutTime());
        // Include both the decimal-to-float boundary and the SDK parser's
        // rounded boundary. Short decimal inputs can land on adjacent floats.
        CubismMotionJson parsed((const csmByte *)bytes.bytes, bytes.length);
        for (int c = 0; c < parsed.GetMotionCurveCount(); c++) {
          if (parsed.IsExistMotionCurveFadeInTime(c))
            add(parsed.GetMotionCurveFadeInTime(c));
          if (parsed.IsExistMotionCurveFadeOutTime(c))
            add(duration - parsed.GetMotionCurveFadeOutTime(c));
          int length = parsed.GetMotionCurveSegmentCount(c);
          for (int j = 0; j < length;) {
            add(parsed.GetMotionCurveSegment(c, j));
            if (j + 2 >= length)
              break;
            j += parsed.GetMotionCurveSegment(c, j + 2) == 1 ? 7 : 3;
          }
        }
        for (NSDictionary *curve in json[@"Curves"]) {
          NSArray *s = curve[@"Segments"];
          for (int i = 0; i < s.count;) {
            add([s[i] floatValue]);
            if (i + 2 >= s.count)
              break;
            i += [s[i + 2] intValue] == 1 ? 7 : 3;
          }
        }
        for (int i = 1; i < 32; i++)
          times.insert(duration * i / 32);
        NSString *path = [folder
            stringByAppendingPathComponent:[NSString stringWithFormat:@"%d.bin",
                                                                      index++]];
        auto file = fopen(path.fileSystemRepresentation, "wb");
        if (!file)
          return 22;
        int count = model->GetParameterCount();
        std::vector<float> base(count), out(count);
        for (int i = 0; i < count; i++)
          base[i] = model->GetParameterDefaultValue(i);
        CubismMotionQueueEntry q;
        for (float t : times) {
          for (int i = 0; i < count; i++)
            model->SetParameterValue(i, base[i]);
          clip->UpdateParameters(model, &q, t);
          for (int i = 0; i < count; i++)
            out[i] = model->GetParameterValue(i);
          fwrite(&t, 4, 1, file);
          fwrite(out.data(), 4, count, file);
        }
        fclose(file);
        ACubismMotion::Delete(clip);
      }
  return 0;
}
static int traceTransitions(CubismModel *model, NSString *dir) {
  auto key = CubismFramework::GetIdManager()->GetId("ParamAngleX");
  auto read = [&](NSString *name) {
    return [NSData
        dataWithContentsOfFile:[dir stringByAppendingPathComponent:name]];
  };
  auto results = [NSMutableArray new];
  for (int a = 0; a < 4; a++)
    for (int b = 0; b < 4; b++) {
      CubismExpressionMotionManager manager;
      CubismMotionManager motions;
      motions.SetEventCallback(
          [](const CubismMotionQueueManager *, const csmString &, void *) {});
      auto samples = [NSMutableArray new];
      for (int step = 0; step <= 20; step++) {
        if (step == 0 || step == 5 || step == 7) {
          auto bytes = read([NSString
              stringWithFormat:@"face%d.exp3.json", step == 0   ? a
                                                    : step == 5 ? b
                                                                : (a + b) % 4]);
          manager.StartMotion(CubismExpressionMotion::Create(
                                  (const csmByte *)bytes.bytes, bytes.length),
                              true);
          bytes = read([NSString stringWithFormat:@"%d-2-%d-0.motion3.json",
                                                  step == 0   ? 0
                                                  : step == 5 ? 1
                                                              : 3,
                                                  step == 0 ? a : b]);
          auto clip =
              CubismMotion::Create((const csmByte *)bytes.bytes, bytes.length);
          clip->SetLoop(true);
          motions.StartMotionPriority(clip, true, 1);
        }
        float dt = step == 0 || step == 5 || step == 7 ? 0 : 0.0625f;
        model->SetParameterValue(key, 2.f);
        manager.UpdateMotion(model, dt);
        float face = model->GetParameterValue(key);
        model->SetParameterValue(key, 2.f);
        motions.UpdateMotion(model, dt);
        [samples addObject:@[ @(face), @(model->GetParameterValue(key)) ]];
      }
      [results addObject:samples];
    }
  return
      [[NSJSONSerialization dataWithJSONObject:results options:0 error:nil]
          writeToFile:[dir stringByAppendingPathComponent:@"transitions.json"]
           atomically:YES]
          ? 0
          : 23;
}
