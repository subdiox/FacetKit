#pragma once
#import <Metal/Metal.h>
static inline void FKBlendState(MTLRenderPipelineColorAttachmentDescriptor *c,
                                int k) {
  c.blendingEnabled = k < 4;
  c.sourceRGBBlendFactor =
      k == 2 ? MTLBlendFactorDestinationColor : MTLBlendFactorOne;
  c.destinationRGBBlendFactor =
      k == 1 ? MTLBlendFactorOne : MTLBlendFactorOneMinusSourceAlpha;
  c.sourceAlphaBlendFactor = k ? MTLBlendFactorZero : MTLBlendFactorOne;
  c.destinationAlphaBlendFactor =
      k ? MTLBlendFactorOne : MTLBlendFactorOneMinusSourceAlpha;
}
