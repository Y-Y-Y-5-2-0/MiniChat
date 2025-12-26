import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import util from '@ohos.util';

@Entry
@Component
struct Index {
  @State originalPixelMap: image.PixelMap | null = null;
  @State imageBase64Str: string = '';
  @State targetPixelMap: image.PixelMap | null = null;

  // 从相册选择图片并进行预览
  selectPhoto() {
    try {
      let photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
      photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 1;
      let photoPicker = new photoAccessHelper.PhotoViewPicker();
      photoPicker.select(photoSelectOptions).then((photoSelectResult: photoAccessHelper.PhotoSelectResult) => {
        let result = JSON.stringify(photoSelectResult);
        console.info(`PhotoViewPicker.select successfully, PhotoSelectResult uri: ${result}`);
        let uri = photoSelectResult.photoUris[0];
        // 获取到图片或者视频文件的URI后进行文件读取等操作
        let file: fs.File | null = null;
        try {
          file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
          const imageSourceApi = image.createImageSource(file.fd);
          this.originalPixelMap = imageSourceApi.createPixelMapSync();
          let num = this.originalPixelMap.getPixelBytesNumber();
          let readBuffer: ArrayBuffer = new ArrayBuffer(num);
          this.originalPixelMap.readPixelsToBufferSync(readBuffer);
          let utilBase64Helper = new util.Base64Helper();
          // 获取到图片Base64字符串
          this.imageBase64Str = utilBase64Helper.encodeToStringSync(new Uint8Array(readBuffer));
          imageSourceApi.release();
          this.base64ToPixmap();
        } catch (e) {
          let err: BusinessError = e as BusinessError;
          console.error(`PhotoViewPicker failed with err: ${err.code}, ${err.message}`);
        } finally {
          // 释放资源
          if (file !== null) {
            fs.closeSync(file.fd);
          }
        }
      }).catch((err: BusinessError) => {
        console.error(`PhotoViewPicker.select failed with err: ${err.code}, ${err.message}`);
      });
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error(`PhotoViewPicker failed with err: ${err.code}, ${err.message}`);
    }
  }

  // 将Base64编码的字符串转换为PixelMap
  base64ToPixmap() {
    try {
      let utilBase64Helper = new util.Base64Helper();
      let pixelFormat = this.originalPixelMap?.getImageInfoSync().pixelFormat;
      let height = this.originalPixelMap?.getImageInfoSync().size.height as number;
      let width = this.originalPixelMap?.getImageInfoSync().size.width as number;
      let opts: image.InitializationOptions =
        { editable: true, srcPixelFormat: pixelFormat, size: { height: height, width: width } };
      let imageUint8 = utilBase64Helper.decodeSync(this.imageBase64Str).buffer;
      this.targetPixelMap = image.createPixelMapSync(imageUint8, opts);
    } catch (e) {
      console.error(`base64ToPixmap failed with err: ${e.code}, ${e.message}`);
    }
  }

  build() {
    Column({ space: 10 }) {
      Button('获取展示Base64图片')
        .onClick(() => {
          this.selectPhoto();
        });
      Text('原始图片');
      Image(this.originalPixelMap == null ? $r('app.media.startIcon') : this.originalPixelMap)
        .width('200vp');

      Text('Base64图片');
      Image(this.targetPixelMap == null ? $r('app.media.startIcon') : this.targetPixelMap)
        .width('200vp');
    }
    .height('100%')
    .width('100%');
  }
}