#import <RNLiveMarkdown/RCTTextInput+LiveMarkdownPaste.h>

#import <React/RCTUITextField.h>
#import <React/RCTUITextView.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>

#pragma mark - Per-view handler (associated object)

static const void *kLiveMarkdownPasteImagesHandlerKey = &kLiveMarkdownPasteImagesHandlerKey;

@implementation UIView (LiveMarkdownPaste)

- (void)setLiveMarkdownPasteImagesHandler:(LiveMarkdownPasteImagesHandler)handler
{
  objc_setAssociatedObject(self, kLiveMarkdownPasteImagesHandlerKey, handler, OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (LiveMarkdownPasteImagesHandler)liveMarkdownPasteImagesHandler
{
  return objc_getAssociatedObject(self, kLiveMarkdownPasteImagesHandlerKey);
}

@end

#pragma mark - Pasteboard image extraction (ported from the enriched editor)

static NSDictionary *LiveMarkdownDetectImageFormat(NSString *type)
{
  if ([type isEqual:UTTypeJPEG.identifier]) {
    return @{@"ext" : @"jpg", @"mime" : @"image/jpeg"};
  } else if ([type isEqual:UTTypePNG.identifier]) {
    return @{@"ext" : @"png", @"mime" : @"image/png"};
  } else if ([type isEqual:UTTypeGIF.identifier]) {
    return @{@"ext" : @"gif", @"mime" : @"image/gif"};
  } else if ([type isEqual:UTTypeHEIC.identifier]) {
    return @{@"ext" : @"heic", @"mime" : @"image/heic"};
  } else if ([type isEqual:UTTypeWebP.identifier]) {
    return @{@"ext" : @"webp", @"mime" : @"image/webp"};
  } else if ([type isEqual:UTTypeTIFF.identifier]) {
    return @{@"ext" : @"tiff", @"mime" : @"image/tiff"};
  }
  return nil;
}

static NSData *LiveMarkdownDataForImage(UIImage *image, NSString *type)
{
  if ([type isEqual:UTTypePNG.identifier]) {
    return UIImagePNGRepresentation(image);
  }
  return UIImageJPEGRepresentation(image, 1.0);
}

static NSString *LiveMarkdownSaveToTempFile(NSData *data, NSString *ext)
{
  if (!data) {
    return nil;
  }
  NSString *fileName = [NSString stringWithFormat:@"%@.%@", [NSUUID UUID].UUIDString, ext];
  NSString *filePath = [NSTemporaryDirectory() stringByAppendingPathComponent:fileName];
  if ([data writeToFile:filePath atomically:YES]) {
    return [NSURL fileURLWithPath:filePath].absoluteString;
  }
  return nil;
}

/// Extracts every image on the general pasteboard, writing each to a temp file.
/// Returns an array of `{uri, type, width, height}` dictionaries (possibly empty).
static NSArray<NSDictionary *> *LiveMarkdownExtractPasteboardImages(void)
{
  UIPasteboard *pasteboard = [UIPasteboard generalPasteboard];
  if (!pasteboard.hasImages) {
    return @[];
  }

  NSMutableArray<NSDictionary *> *foundImages = [NSMutableArray new];

  for (NSDictionary<NSString *, id> *item in pasteboard.items) {
    BOOL added = NO;
    for (NSString *type in item.allKeys) {
      if (added) {
        break;
      }

      NSData *imageData = nil;
      if ([type isEqual:UTTypeJPEG.identifier] || [type isEqual:UTTypePNG.identifier] ||
          [type isEqual:UTTypeHEIC.identifier] || [type isEqual:UTTypeTIFF.identifier]) {
        id value = item[type];
        if ([value isKindOfClass:[NSData class]]) {
          imageData = (NSData *)value;
        } else if ([value isKindOfClass:[UIImage class]]) {
          imageData = LiveMarkdownDataForImage((UIImage *)value, type);
        }
      } else if ([type isEqual:UTTypeWebP.identifier] || [type isEqual:UTTypeGIF.identifier]) {
        imageData = [pasteboard dataForPasteboardType:type];
      }

      if (!imageData) {
        continue;
      }

      NSDictionary *info = LiveMarkdownDetectImageFormat(type);
      if (!info) {
        continue;
      }

      UIImage *image = [UIImage imageWithData:imageData];
      if (!image) {
        continue;
      }

      NSString *path = LiveMarkdownSaveToTempFile(imageData, info[@"ext"]);
      if (path) {
        added = YES;
        [foundImages addObject:@{
          @"uri" : path,
          @"type" : info[@"mime"],
          @"width" : @(image.size.width),
          @"height" : @(image.size.height),
        }];
      }
    }
  }

  return foundImages;
}

#pragma mark - Swizzling

static void LiveMarkdownSwizzle(Class targetClass, SEL originalSelector, SEL swizzledSelector)
{
  Method originalMethod = class_getInstanceMethod(targetClass, originalSelector);
  Method swizzledMethod = class_getInstanceMethod(targetClass, swizzledSelector);
  if (!originalMethod || !swizzledMethod) {
    return;
  }
  // Add the swizzled implementation under the original selector if the class only
  // inherits the original method, so we never mutate a superclass implementation.
  BOOL didAddMethod = class_addMethod(targetClass, originalSelector, method_getImplementation(swizzledMethod),
                                      method_getTypeEncoding(swizzledMethod));
  if (didAddMethod) {
    class_replaceMethod(targetClass, swizzledSelector, method_getImplementation(originalMethod),
                        method_getTypeEncoding(originalMethod));
  } else {
    method_exchangeImplementations(originalMethod, swizzledMethod);
  }
}

/// Shared paste handling: if a handler is installed and the pasteboard has images,
/// emit them and consume the paste. Returns YES when the paste was consumed.
static BOOL LiveMarkdownHandlePaste(UIView *view)
{
  LiveMarkdownPasteImagesHandler handler = view.liveMarkdownPasteImagesHandler;
  if (handler == nil) {
    return NO;
  }
  NSArray<NSDictionary *> *images = LiveMarkdownExtractPasteboardImages();
  if (images.count == 0) {
    return NO;
  }
  handler(images);
  return YES;
}

@implementation RCTUITextView (LiveMarkdownPaste)

+ (void)load
{
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    LiveMarkdownSwizzle(self, @selector(paste:), @selector(liveMarkdown_paste:));
    LiveMarkdownSwizzle(self, @selector(canPerformAction:withSender:),
                        @selector(liveMarkdown_canPerformAction:withSender:));
  });
}

- (void)liveMarkdown_paste:(id)sender
{
  if (LiveMarkdownHandlePaste(self)) {
    return;
  }
  [self liveMarkdown_paste:sender];
}

- (BOOL)liveMarkdown_canPerformAction:(SEL)action withSender:(id)sender
{
  if (action == @selector(paste:) && self.liveMarkdownPasteImagesHandler != nil &&
      UIPasteboard.generalPasteboard.hasImages) {
    return YES;
  }
  return [self liveMarkdown_canPerformAction:action withSender:sender];
}

@end

@implementation RCTUITextField (LiveMarkdownPaste)

+ (void)load
{
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    LiveMarkdownSwizzle(self, @selector(paste:), @selector(liveMarkdown_paste:));
    LiveMarkdownSwizzle(self, @selector(canPerformAction:withSender:),
                        @selector(liveMarkdown_canPerformAction:withSender:));
  });
}

- (void)liveMarkdown_paste:(id)sender
{
  if (LiveMarkdownHandlePaste(self)) {
    return;
  }
  [self liveMarkdown_paste:sender];
}

- (BOOL)liveMarkdown_canPerformAction:(SEL)action withSender:(id)sender
{
  if (action == @selector(paste:) && self.liveMarkdownPasteImagesHandler != nil &&
      UIPasteboard.generalPasteboard.hasImages) {
    return YES;
  }
  return [self liveMarkdown_canPerformAction:action withSender:sender];
}

@end
