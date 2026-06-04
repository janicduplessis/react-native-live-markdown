package com.expensify.livemarkdown;

import androidx.annotation.Nullable;

import com.facebook.react.bridge.Arguments;
import com.facebook.react.bridge.WritableArray;
import com.facebook.react.bridge.WritableMap;
import com.facebook.react.uimanager.events.Event;

import java.util.List;

/** Fired when one or more images are pasted into the markdown text input. */
public class OnPasteImagesEvent extends Event<OnPasteImagesEvent> {

  public static final String EVENT_NAME = "onPasteImages";

  private final List<PastedImage> mImages;

  public OnPasteImagesEvent(int surfaceId, int viewId, List<PastedImage> images) {
    super(surfaceId, viewId);
    mImages = images;
  }

  @Override
  public String getEventName() {
    return EVENT_NAME;
  }

  @Nullable
  @Override
  protected WritableMap getEventData() {
    WritableArray imagesArray = Arguments.createArray();
    for (PastedImage image : mImages) {
      WritableMap imageMap = Arguments.createMap();
      imageMap.putString("uri", image.uri);
      imageMap.putString("type", image.type);
      imageMap.putDouble("width", image.width);
      imageMap.putDouble("height", image.height);
      imagesArray.pushMap(imageMap);
    }

    WritableMap eventData = Arguments.createMap();
    eventData.putArray("images", imagesArray);
    return eventData;
  }

  public static class PastedImage {
    public final String uri;
    public final String type;
    public final double width;
    public final double height;

    public PastedImage(String uri, String type, double width, double height) {
      this.uri = uri;
      this.type = type;
      this.width = width;
      this.height = height;
    }
  }
}
