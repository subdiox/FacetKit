#import <MetalKit/MetalKit.h>

NS_ASSUME_NONNULL_BEGIN
typedef struct {
  int owner, order, drawOrder, texture, blend, flags, changes;
  float opacity;
  vector_float3 multiply, screen;
} FKNode;
typedef void *_Nullable (*FKAlloc)(NSInteger bytes, NSInteger alignment);
typedef void (*FKFree)(void *ptr);
typedef void (*FKLog)(const char *message);
NS_SWIFT_UI_ACTOR
@interface FKRenderer : NSObject
- (nullable instancetype)initWithDevice:(id<MTLDevice>)device
                                    moc:(NSData *)data
                               textures:(NSArray<id<MTLTexture>> *)textures;
- (instancetype)init NS_UNAVAILABLE;
+ (nullable FKLog)installLog:(nullable FKLog)callback;
- (nullable instancetype)initWithDevice:(id<MTLDevice>)device
                                    moc:(NSData *)data
                               textures:(NSArray<id<MTLTexture>> *)textures
                               allocate:(nullable FKAlloc)allocate
                          releaseMemory:(nullable FKFree)releaseMemory;
@property(nonatomic, readonly) BOOL usedOfflineShaders;
@property(nonatomic) float zoom;
@property(nonatomic) float opacity;
@property(nonatomic) matrix_float4x4 projection;
@property(nonatomic) BOOL customProjection;
@property(nonatomic) BOOL premultipliedInput;
@property(nonatomic) NSInteger anisotropy;
- (NSArray<NSNumber *> *)descendants:(NSInteger)part;
- (vector_float3)limits:(NSInteger)index;
@property(nonatomic) CGPoint offset;
@property(nonatomic, readonly) NSArray<NSString *> *parameters;
@property(nonatomic, readonly) NSArray<NSString *> *parts;
@property(nonatomic, readonly) NSArray<NSString *> *drawables;
@property(nonatomic, readonly) CGSize canvas;
@property(nonatomic, readonly) NSInteger offscreenCount;
+ (unsigned)coreVersion;
+ (unsigned)latestVersion;
+ (unsigned)versionOf:(NSData *)bytes;
@property(nonatomic) NSInteger globalRepeat, globalCull;
@property(nonatomic) vector_float3 tintColor;
@property(nonatomic) CGRect viewport;
- (NSInteger)parent:(NSInteger)i;
- (NSInteger)partLayer:(NSInteger)i;
- (NSInteger)parameterKind:(NSInteger)i;
- (BOOL)repeating:(NSInteger)i;
- (FKNode)node:(NSInteger)i;
- (NSData *)geometry:(NSInteger)i channel:(NSInteger)channel;
- (nullable id<MTLTexture>)image:(NSInteger)i;
- (BOOL)bind:(id<MTLTexture>)texture slot:(NSInteger)i;
- (void)releaseTargets;
- (BOOL)configureAtlas:(NSInteger)side
               columns:(NSInteger)columns
         highPrecision:(BOOL)high;
@property(nonatomic, readonly, nullable) id<MTLTexture> maskAtlas;
- (CGRect)maskCell:(NSInteger)i;
- (NSArray<NSNumber *> *)keys:(NSInteger)index;
- (void)setRepeat:(NSInteger)index mode:(NSInteger)mode;
- (void)setStyle:(NSInteger)index
        multiply:(vector_float3)mul
          screen:(vector_float3)screen
            cull:(NSInteger)cull;
- (void)blendMotion:(NSInteger)i value:(float)value weight:(float)weight;
- (void)setParameter:(NSInteger)index value:(float)value;
- (NSData *)parameterSnapshot;
- (void)restoreSnapshot:(NSData *)data;
- (float)parameter:(NSInteger)index;
- (void)setPart:(NSInteger)index opacity:(float)value;
- (float)part:(NSInteger)index;
- (BOOL)hit:(NSString *)drawable point:(CGPoint)point;
- (nullable id<MTLCommandBuffer>)render:(MTLRenderPassDescriptor *)pass
                               drawable:(nullable id<CAMetalDrawable>)drawable
                               deadline:(CFTimeInterval)deadline;
@end
NS_ASSUME_NONNULL_END
