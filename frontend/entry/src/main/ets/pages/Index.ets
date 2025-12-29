import picker from '@ohos.file.picker';
import webSocket from '@ohos.net.webSocket';
import fs from '@ohos.file.fs';
import util from '@ohos.util';
import { image } from '@kit.ImageKit';

type MessageType = 'text' | 'image';
type MessageContent = string;

interface MessageInfo {
  type: 'message' | 'system';
  senderName?: string;
  messageType?: MessageType;
  content?: MessageContent;
  timestamp: number;
}

@Entry
@Component
struct Index {
  private readonly serverUrl: string = 'ws://192.168.31.130:8080';
  private socket?: webSocket.WebSocket;
  @State inputText: string = '';
  @State nameInput: string = '';
  @State currentUserName: string = '';
  @State hasJoined: boolean = false;
  @State isConnected: boolean = false;
  @State nextId: number = 1;
  @State messages: MessageInfo[] = [];

  aboutToDisappear() {
    this.socket?.close();
    this.socket = undefined;
  }

  private ensureSocket(): void {
    if (this.socket) {
      return;
    }
    const socket = webSocket.createWebSocket();
    socket.on('open', () => {
      this.isConnected = true;
      this.sendJoin();
    });
    socket.on('message', (err, data) => {
      const payload:MessageInfo = JSON.parse(data+"") ;
      if (!payload) {
        return;
      }
      if (payload.type === 'system') {
        this.appendSystemMessage(payload.content ?? 'System message', payload.timestamp);
        return;
      }
      if (payload.type === 'message') {
        this.appendRemoteMessage(payload);
      }
    });
    socket.on('close', () => {
      this.isConnected = false;
    });
    socket.on('error', () => {
      this.isConnected = false;
    });
    socket.connect(this.serverUrl);
    this.socket = socket;
  }

  // private parsePayload(data: ESObject): ESObject | null {
  //   try {
  //     if (typeof data === 'string') {
  //       return JSON.parse(data);
  //     }
  //     if (typeof data === 'object' && data !== null) {
  //       const maybe = data as SendReq;
  //       if (maybe.data) {
  //         return JSON.parse(maybe.data);
  //       }
  //       if (maybe.message) {
  //         return JSON.parse(maybe.message);
  //       }
  //     }
  //   } catch (error) {
  //     console.error('Invalid message payload.', error);
  //   }
  //   return null;
  // }

  private sendJoin(): void {
    if (!this.currentUserName) {
      return;
    }
    this.socket?.send(JSON.stringify({ type: 'join', name: this.currentUserName }));
  }

  private sendTextMessage(): void {
    const text = this.inputText.trim();
    if (!text || !this.isConnected) {
      return;
    }
    this.socket?.send(
      JSON.stringify({
        type: 'message',
        messageType: 'text',
        content: text,
        timestamp: Date.now()
      })
    );
    this.inputText = '';
  }

  private async sendImageMessage(): Promise<void> {
    try {
      const photoPicker = new picker.PhotoViewPicker();
      const selectOptions = new picker.PhotoSelectOptions();
      selectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      selectOptions.maxSelectNumber = 1;
      const result = await photoPicker.select(selectOptions);
      if (!result.photoUris || result.photoUris.length === 0) {
        return;
      }
      if (!this.isConnected) {
        return;
      }
      const imageBase64 = await this.readImageAsBase64(result.photoUris[0]);
      this.socket?.send(JSON.stringify({
          type: 'message',
          messageType: 'image',
          content: imageBase64,
          timestamp: Date.now()
        })
      );
    } catch (error) {
      console.error('Image select failed.', error);
    }
  }

  private async readImageAsBase64(uri: string): Promise<string> {
    // const file = await fs.open(uri, fs.OpenMode.READ_ONLY);
    // const stat = await fs.stat(file.fd);
    // const buffer = new ArrayBuffer(stat.size);
    // await fs.read(file.fd, buffer);
    // await fs.close(file.fd);
    // const base64:ESObject = new util.Base64Helper().encodeToStringSync(new Uint8Array(buffer));
    // return `${base64}`;

    const file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
    const imageSourceApi = image.createImageSource(file.fd);
    const originalPixelMap = imageSourceApi.createPixelMapSync({desiredSize: { width: 300, height: 300 }});
    let num = originalPixelMap.getPixelBytesNumber();
    let readBuffer: ArrayBuffer = new ArrayBuffer(num);
    originalPixelMap.readPixelsToBufferSync(readBuffer);
    let utilBase64Helper = new util.Base64Helper();
    // 获取到图片Base64字符串
    return utilBase64Helper.encodeToStringSync(new Uint8Array(readBuffer));
  }

  private formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const hours = `${date.getHours()}`.padStart(2, '0');
    const minutes = `${date.getMinutes()}`.padStart(2, '0');
    return `${hours}:${minutes}`;
  }

  private appendSystemMessage(message: string, timestamp?: number): void {
    this.messages.push({
      senderName: 'System',
      type: 'system',
      content: message,
      timestamp: timestamp ?? Date.now()
    });
  }

  private appendRemoteMessage(payload: MessageInfo): void {
    if (!payload.content || !payload.messageType) {
      return;
    }
    this.messages.push({
      senderName: payload.senderName ?? 'Anonymous',
      type: 'message',
      messageType: payload.messageType,
      content: payload.content,
      timestamp: payload.timestamp ?? Date.now()
    });
  }

  private isSelfMessage(senderName: string): boolean {
    return senderName === this.currentUserName;
  }

  @Builder
  NameEntry() {
    Column() {
      Text('Enter your chat name')
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .margin({ bottom: 16 });
      TextInput({ text: this.nameInput, placeholder: 'Your name' })
        .onChange((value: string) => {
          this.nameInput = value;
        })
        .height(44)
        .padding({ left: 12, right: 12 })
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .margin({ bottom: 16 });
      Button('Enter Chat')
        .height(44)
        .onClick(() => {
          const name = this.nameInput.trim();
          if (!name) {
            return;
          }
          this.currentUserName = name;
          this.hasJoined = true;
          this.ensureSocket();
        });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor('#F6F7FB')
    .padding({ left: 24, right: 24 });
  }

  @Builder
  MessageBubble(message: MessageInfo) {
    if (message.type === 'system') {
      Row() {
        Text(message.content)
          .fontSize(12)
          .fontColor('#8A8A8A')
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor('#E6EAF2')
          .borderRadius(12);
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ top: 4, bottom: 4 });
    } else

    Row() {
      Column() {
        Text(`${message.senderName} · ${this.formatTime(message.timestamp)}`)
          .fontSize(12)
          .fontColor('#666666')
          .margin({ bottom: 4 });
        if (message.messageType === 'text') {
          Text(message.content)
            .fontSize(16)
            .fontColor('#1f1f1f')
            .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            .backgroundColor(this.isSelfMessage(message.senderName) ? '#D6F2C6' : '#FFFFFF')
            .borderRadius(10);
        } else {
          Image(image.createPixelMapSync((new util.Base64Helper().decodeSync(message.content)).buffer, {size:{height:300,width:300}}))
            .width(140)
            .height(140)
            .objectFit(ImageFit.Contain)
            .borderRadius(10);
        }
      }
      .alignItems(this.isSelfMessage(message.senderName) ? HorizontalAlign.End : HorizontalAlign.Start)
      .width('80%');
    }
    .width('100%')
    .justifyContent(this.isSelfMessage(message.senderName) ? FlexAlign.End : FlexAlign.Start)
    .padding({ left: 12, right: 12, top: 8, bottom: 8 });
  }

  @Builder
  ComposerRow() {
    Row() {
      TextInput({ text: this.inputText, placeholder: 'Type a message' })
        .onChange((value: string) => {
          this.inputText = value;
        })
        .layoutWeight(1)
        .height(40)
        .padding({ left: 12, right: 12 })
        .backgroundColor('#FFFFFF')
        .borderRadius(8);

      Button('Send')
        .margin({ left: 8 })
        .height(40)
        .onClick(() => {
          this.sendTextMessage();
        });

      Button('Image')
        .margin({ left: 8 })
        .height(40)
        .onClick(() => {
          this.sendImageMessage();
        });
    }
    .padding({ left: 12, right: 12, top: 4, bottom: 12 });
  }

  build() {
    if (!this.hasJoined) {
      this.NameEntry();
    } else

    Column() {
      Row() {
        Text(this.isConnected ? 'Connected' : 'Connecting...')
          .fontSize(12)
          .fontColor(this.isConnected ? '#3A7BFF' : '#999999');
      }
      .padding({ left: 12, right: 12, top: 8, bottom: 4 })
      .backgroundColor('#F0F2F7');

      List() {
        ForEach(this.messages, (message: MessageInfo) => {
          ListItem() {
            this.MessageBubble(message);
          }
        })
      }
      .layoutWeight(1)
      .backgroundColor('#F6F7FB')
      .divider({ strokeWidth: 0 })
      .scrollBar(BarState.Auto);

      Divider()
        .color('#E0E0E0')
        .strokeWidth(1);

      this.ComposerRow();
    }
    .height('100%')
    .width('100%');
  }
}
