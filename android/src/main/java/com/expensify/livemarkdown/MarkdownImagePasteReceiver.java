package com.expensify.livemarkdown;

import android.content.ClipData;
import android.graphics.BitmapFactory;
import android.net.Uri;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.util.Pair;
import android.view.View;
import android.webkit.MimeTypeMap;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.core.util.Predicate;
import androidx.core.view.ContentInfoCompat;
import androidx.core.view.OnReceiveContentListener;

import com.facebook.react.bridge.ReactContext;
import com.facebook.react.uimanager.UIManagerHelper;
import com.facebook.react.uimanager.events.EventDispatcher;

import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.List;

/**
 * Intercepts pasted/dropped images on the backing EditText, writes them to temp
 * files, and emits an `onPasteImages` event for the decorator. Non-image content
 * (e.g. text) is returned so the platform handles it normally. Mirrors the
 * enriched editor's RichContentReceiver.
 */
public class MarkdownImagePasteReceiver implements OnReceiveContentListener {

  public static final String[] MIME_TYPES = new String[] {"image/*"};

  private static final String TAG = "MarkdownImagePaste";

  private final MarkdownTextInputDecoratorView mDecorator;
  private final ReactContext mContext;

  public MarkdownImagePasteReceiver(MarkdownTextInputDecoratorView decorator, ReactContext context) {
    mDecorator = decorator;
    mContext = context;
  }

  @Nullable
  @Override
  public ContentInfoCompat onReceiveContent(@NonNull View view, @NonNull ContentInfoCompat contentInfo) {
    Pair<ContentInfoCompat, ContentInfoCompat> split =
        contentInfo.partition(new Predicate<ClipData.Item>() {
          @Override
          public boolean test(ClipData.Item item) {
            return item.getUri() != null;
          }
        });
    ContentInfoCompat uriContent = split.first;
    ContentInfoCompat remaining = split.second;

    if (uriContent != null) {
      processClipDataInBackground(uriContent.getClip());
    }

    // Return anything we didn't consume (text, etc.) for default handling.
    return remaining;
  }

  private void processClipDataInBackground(final ClipData clip) {
    new Thread(() -> {
      List<OnPasteImagesEvent.PastedImage> results = new ArrayList<>();
      for (int i = 0; i < clip.getItemCount(); i++) {
        ClipData.Item item = clip.getItemAt(i);
        Uri uri = item.getUri();
        if (uri == null) {
          continue;
        }
        String mimeType = getMimeTypeFromUri(uri);
        if (mimeType == null || !mimeType.startsWith("image/")) {
          continue;
        }
        OnPasteImagesEvent.PastedImage result = saveUriToTempFile(uri, mimeType);
        if (result != null) {
          results.add(result);
        }
      }

      if (!results.isEmpty()) {
        new Handler(Looper.getMainLooper()).post(() -> emitOnPasteImages(results));
      }
    }).start();
  }

  private void emitOnPasteImages(List<OnPasteImagesEvent.PastedImage> images) {
    int surfaceId = UIManagerHelper.getSurfaceId(mContext);
    EventDispatcher dispatcher =
        UIManagerHelper.getEventDispatcherForReactTag(mContext, mDecorator.getId());
    if (dispatcher != null) {
      dispatcher.dispatchEvent(new OnPasteImagesEvent(surfaceId, mDecorator.getId(), images));
    }
  }

  @Nullable
  private OnPasteImagesEvent.PastedImage saveUriToTempFile(Uri uri, String mimeType) {
    try {
      String ext = MimeTypeMap.getFileExtensionFromUrl(uri.toString());
      File file = File.createTempFile("temp", "." + ext, mContext.getCacheDir());

      try (InputStream input = mContext.getContentResolver().openInputStream(uri);
          FileOutputStream output = new FileOutputStream(file)) {
        if (input == null) {
          return null;
        }
        byte[] buffer = new byte[8192];
        int read;
        while ((read = input.read(buffer)) != -1) {
          output.write(buffer, 0, read);
        }
      }

      BitmapFactory.Options options = new BitmapFactory.Options();
      options.inJustDecodeBounds = true;
      BitmapFactory.decodeFile(file.getAbsolutePath(), options);

      return new OnPasteImagesEvent.PastedImage(
          "file://" + file.getAbsolutePath(), mimeType, options.outWidth, options.outHeight);
    } catch (Exception e) {
      Log.e(TAG, "Failed to save pasted image URI: " + uri, e);
      return null;
    }
  }

  @Nullable
  private String getMimeTypeFromUri(Uri uri) {
    String mimeType = mContext.getContentResolver().getType(uri);
    if (mimeType == null) {
      String ext = MimeTypeMap.getFileExtensionFromUrl(uri.toString());
      mimeType = MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext);
    }
    return mimeType;
  }
}
