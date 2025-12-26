import picker from '@ohos.file.picker';

type MessageType = 'text' | 'image';
type MessageContent = string | Resource;

interface UserInfo {
  id: number;
  name: string;
}

interface MessageInfo {
  id: number;
  senderId: number;
  type: MessageType;
  content: MessageContent;
  timestamp: number;
}

@Entry
@Component
struct Index {
  @State inputText: string = '';
  @State activeUserId: number = 1;
  @State nextId: number = 4;
  @State users: UserInfo[] = [
    { id: 1, name: 'Alice' },
    { id: 2, name: 'Ben' },
    { id: 3, name: 'Cindy' }
  ];
  @State messages: MessageInfo[] = [
    { id: 1, senderId: 1, type: 'text', content: 'Hi team!', timestamp: Date.now() - 120000 },
    { id: 2, senderId: 2, type: 'text', content: 'Hello Alice.', timestamp: Date.now() - 90000 },
    { id: 3, senderId: 3, type: 'image', content: $r('app.media.startIcon'), timestamp: Date.now() - 60000 }
  ];

  private appendTextMessage(): void {
    const text = this.inputText.trim();
    if (!text) {
      return;
    }
    this.messages = [...this.messages, {
      id: this.nextId++,
      senderId: this.activeUserId,
      type: 'text',
      content: text,
      timestamp: Date.now()
    }];
    this.inputText = '';
  }

  private async appendImageMessage(): Promise<void> {
    try {
      const photoPicker = new picker.PhotoViewPicker();
      const selectOptions = new picker.PhotoSelectOptions();
      selectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      selectOptions.maxSelectNumber = 1;
      const result = await photoPicker.select(selectOptions);
      if (!result.photoUris || result.photoUris.length === 0) {
        return;
      }
      this.messages = [...this.messages, {
        id: this.nextId++,
        senderId: this.activeUserId,
        type: 'image',
        content: result.photoUris[0],
        timestamp: Date.now()
      }];
    } catch (error) {
      console.error('Image select failed.', error);
    }
  }

  private isActiveSender(senderId: number): boolean {
    return senderId === this.activeUserId;
  }

  private getUserName(senderId: number): string {
    const found = this.users.find((user) => user.id === senderId);
    return found ? found.name : 'Unknown';
  }

  private formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const hours = `${date.getHours()}`.padStart(2, '0');
    const minutes = `${date.getMinutes()}`.padStart(2, '0');
    return `${hours}:${minutes}`;
  }

  @Builder
  MessageBubble(message: MessageInfo) {
    Row() {
      Column() {
        Text(`${this.getUserName(message.senderId)} · ${this.formatTime(message.timestamp)}`)
          .fontSize(12)
          .fontColor('#666666')
          .margin({ bottom: 4 });
        if (message.type === 'text') {
          Text(message.content as string)
            .fontSize(16)
            .fontColor('#1f1f1f')
            .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            .backgroundColor(this.isActiveSender(message.senderId) ? '#D6F2C6' : '#FFFFFF')
            .borderRadius(10);
        } else {
          if (typeof message.content === 'string') {
            Image(message.content as string)
              .width(120)
              .height(120)
              .objectFit(ImageFit.Contain)
              .borderRadius(10);
          } else {
            Image(message.content as Resource)
              .width(120)
              .height(120)
              .objectFit(ImageFit.Contain)
              .borderRadius(10);
          }
        }
      }
      .alignItems(this.isActiveSender(message.senderId) ? HorizontalAlign.End : HorizontalAlign.Start)
      .width('80%');
    }
    .width('100%')
    .justifyContent(this.isActiveSender(message.senderId) ? FlexAlign.End : FlexAlign.Start)
    .padding({ left: 12, right: 12, top: 8, bottom: 8 });
  }

  @Builder
  UserSwitchRow() {
    Row() {
      ForEach(this.users, (user: UserInfo) => {
        Button(user.name)
          .backgroundColor(this.activeUserId === user.id ? '#3A7BFF' : '#E6EAF2')
          .fontColor(this.activeUserId === user.id ? '#FFFFFF' : '#1F1F1F')
          .margin({ right: 8 })
          .height(32)
          .onClick(() => {
            this.activeUserId = user.id;
          });
      })
    }
    .justifyContent(FlexAlign.Start)
    .padding({ left: 12, right: 12, top: 8, bottom: 4 });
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
          this.appendTextMessage();
        });

      Button('Image')
        .margin({ left: 8 })
        .height(40)
        .onClick(() => {
          this.appendImageMessage();
        });
    }
    .padding({ left: 12, right: 12, top: 4, bottom: 12 });
  }

  build() {
    Column() {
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

      Column() {
        this.UserSwitchRow();
        this.ComposerRow();
      }
      .backgroundColor('#F0F2F7');
    }
    .height('100%')
    .width('100%');
  }
}
