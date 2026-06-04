#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Called with an array of `{uri, type, width, height}` dictionaries when one or
/// more images are pasted into a text view that has a handler installed.
typedef void (^LiveMarkdownPasteImagesHandler)(NSArray<NSDictionary *> *images);

@interface UIView (LiveMarkdownPaste)

- (void)setLiveMarkdownPasteImagesHandler:(nullable LiveMarkdownPasteImagesHandler)handler;
- (nullable LiveMarkdownPasteImagesHandler)liveMarkdownPasteImagesHandler;

@end

NS_ASSUME_NONNULL_END
