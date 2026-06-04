import {codegenNativeComponent} from 'react-native';
import type {ColorValue, ViewProps} from 'react-native';

import type {Double, Float, Int32, DirectEventHandler} from 'react-native/Libraries/Types/CodegenTypes';

interface CodeBlockStyle {
  fontFamily: string;
  fontSize: Float;
  color: ColorValue;
  backgroundColor: ColorValue;
  borderColor?: ColorValue;
  borderWidth?: Float;
  borderRadius?: Float;
  borderStyle?: string;
  padding?: Float;
  paddingVertical?: Float;
  paddingHorizontal?: Float;
}

interface MarkdownStyle {
  syntax: {
    color: ColorValue;
  };
  emoji: {
    fontSize: Float;
    fontFamily: string;
  };
  link: {
    color: ColorValue;
  };
  h1: {
    fontSize: Float;
  };
  h2: {
    fontSize: Float;
  };
  h3: {
    fontSize: Float;
  };
  h4: {
    fontSize: Float;
  };
  h5: {
    fontSize: Float;
  };
  h6: {
    fontSize: Float;
  };
  blockquote: {
    borderColor: ColorValue;
    borderWidth: Float;
    marginLeft: Float;
    paddingLeft: Float;
  };
  code: CodeBlockStyle & {
    h1NestedFontSize?: Float;
  };
  pre: CodeBlockStyle;
  mentionHere: {
    color: ColorValue;
    backgroundColor: ColorValue;
    borderRadius?: Float;
  };
  mentionUser: {
    color: ColorValue;
    backgroundColor: ColorValue;
    borderRadius?: Float;
  };
  mentionReport: {
    color: ColorValue;
    backgroundColor: ColorValue;
    borderRadius?: Float;
  };
  inlineImage: {
    minWidth: Float;
    minHeight: Float;
    maxWidth: Float;
    maxHeight: Float;
    marginTop: Float;
    marginBottom: Float;
    borderRadius: Float;
  };
  loadingIndicatorContainer?: {
    backgroundColor?: ColorValue;
    borderWidth?: Float;
    borderColor?: ColorValue;
    borderRadius?: Float;
    width?: Float;
    height?: Float;
  };
  loadingIndicator?: {
    primaryColor?: ColorValue;
    secondaryColor?: ColorValue;
    width?: Float;
    height?: Float;
    borderWidth?: Float;
  };
}

type OnPasteImagesEvent = {
  images: {
    uri: string;
    type: string;
    width: Double;
    height: Double;
  }[];
};

interface NativeProps extends ViewProps {
  markdownStyle: MarkdownStyle;
  parserId: Int32;
  onPasteImages?: DirectEventHandler<OnPasteImagesEvent>;
}

export default codegenNativeComponent<NativeProps>('MarkdownTextInputDecoratorView', {
  interfaceOnly: true,
});

export type {MarkdownStyle};
