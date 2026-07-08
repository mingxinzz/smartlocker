/**
 * AI Chat Page (AI 小组手对话界面)
 * DeepSeek-powered assistant for the Smart Pickup Locker app
 */
import { router } from '@kit.ArkUI';
import { Constants } from '../common/Constants';
import { AiService } from '../services/AiService';
import { StorageService } from '../services/StorageService';
import { ChatMessage, AiResponseData } from '../model/DataModels';

@Entry
@Component
export struct AiChatPage {
  @State messages: ChatMessage[] = [];
  @State inputText: string = '';
  @State isLoading: boolean = false;
  @State currentRole: string = Constants.ROLE_RIDER;
  private scroller: Scroller = new Scroller();

  // Quick suggestion chips
  private readonly quickSuggestions: string[] = [
    '如何存餐？',
    '如何取餐？',
    '取餐码忘了怎么办？',
    '如何切换身份？'
  ];

  async aboutToAppear(): Promise<void> {
    this.currentRole = await StorageService.getRole();
    // Welcome message
    const welcomeMsg: ChatMessage = {
      role: 'assistant',
      content: `你好！我是智能取餐柜 AI 助手"小智" 👋\n当前身份：${this.currentRole === Constants.ROLE_RIDER ? '骑手' : '顾客'}\n有什么可以帮助你的吗？`,
      timestamp: Date.now()
    };
    this.messages = [welcomeMsg];
  }

  async sendMessage(): Promise<void> {
    const text = this.inputText.trim();
    if (!text || this.isLoading) {
      return;
    }

    // Add user message
    const userMsg: ChatMessage = {
      role: 'user',
      content: text,
      timestamp: Date.now()
    };
    this.messages = this.messages.concat([userMsg]);
    this.inputText = '';
    this.isLoading = true;

    // Scroll to bottom
    setTimeout(() => {
      this.scroller.scrollEdge(Edge.Bottom);
    }, 50);

    // Call AI service
    try {
      const history = this.messages.slice(0, -1); // exclude the just-added user message
      const result = await AiService.chat(text, history);

      if (result.success && result.data) {
        const data = result.data as AiResponseData;
        const aiContent: string = data.content || '';
        const aiMsg: ChatMessage = {
          role: 'assistant',
          content: aiContent,
          timestamp: Date.now()
        };
        this.messages = this.messages.concat([aiMsg]);
      } else {
        const errorMsg: ChatMessage = {
          role: 'assistant',
          content: `抱歉，${result.error || '请求失败，请稍后重试'}`,
          timestamp: Date.now()
        };
        this.messages = this.messages.concat([errorMsg]);
      }
    } catch (err) {
      const errMsg: ChatMessage = {
        role: 'assistant',
        content: `网络异常，请检查网络连接后重试`,
        timestamp: Date.now()
      };
      this.messages = this.messages.concat([errMsg]);
    } finally {
      this.isLoading = false;
      setTimeout(() => {
        this.scroller.scrollEdge(Edge.Bottom);
      }, 50);
    }
  }

  onQuickSuggestion(text: string): void {
    this.inputText = text;
    this.sendMessage();
  }

  formatTime(ts: number): string {
    const d = new Date(ts);
    const p = (n: number) => String(n).padStart(2, '0');
    return `${p(d.getHours())}:${p(d.getMinutes())}`;
  }

  @Builder
  buildMessageBubble(msg: ChatMessage, isUser: boolean) {
    Row() {
      if (!isUser) {
        // AI avatar
        Text('小').fontSize(12).fontWeight(FontWeight.Bold).fontColor(Constants.COLOR_WHITE)
          .width(32).height(32).borderRadius(16)
          .backgroundColor(Constants.COLOR_PRIMARY).textAlign(TextAlign.Center)
          .margin({ right: 10 })
      }

      Column() {
        // Message bubble
        Text(msg.content)
          .fontSize(15)
          .fontColor(isUser ? Constants.COLOR_WHITE : Constants.COLOR_TEXT_PRIMARY)
          .padding({ left: 14, right: 14, top: 10, bottom: 10 })
          .borderRadius({
            topLeft: isUser ? 16 : 4,
            topRight: isUser ? 4 : 16,
            bottomLeft: 16,
            bottomRight: 16
          })
          .backgroundColor(isUser ? Constants.COLOR_PRIMARY : Constants.COLOR_WHITE)
          .border({
            width: isUser ? 0 : 1,
            color: Constants.COLOR_BORDER,
            style: BorderStyle.Solid
          })
          .constraintSize({ maxWidth: '75%' })

        // Time
        Text(this.formatTime(msg.timestamp))
          .fontSize(10)
          .fontColor(Constants.COLOR_TEXT_SECONDARY)
          .margin({ top: 4 })
      }
      .alignItems(isUser ? HorizontalAlign.End : HorizontalAlign.Start)

      if (isUser) {
        // User avatar
        Text(this.currentRole === Constants.ROLE_RIDER ? '骑' : '客')
          .fontSize(12).fontWeight(FontWeight.Bold).fontColor(Constants.COLOR_WHITE)
          .width(32).height(32).borderRadius(16)
          .backgroundColor('#6C757D').textAlign(TextAlign.Center)
          .margin({ left: 10 })
      }
    }
    .width('100%')
    .justifyContent(isUser ? FlexAlign.End : FlexAlign.Start)
    .padding({ left: 16, right: 16, top: 6, bottom: 6 })
  }

  @Builder
  buildLoadingBubble() {
    Row() {
      Text('小').fontSize(12).fontWeight(FontWeight.Bold).fontColor(Constants.COLOR_WHITE)
        .width(32).height(32).borderRadius(16)
        .backgroundColor(Constants.COLOR_PRIMARY).textAlign(TextAlign.Center)
        .margin({ right: 10 })

      Row() {
        LoadingProgress()
          .width(18).height(18)
          .color(Constants.COLOR_PRIMARY)
        Text('思考中...')
          .fontSize(14)
          .fontColor(Constants.COLOR_TEXT_SECONDARY)
          .margin({ left: 8 })
      }
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .borderRadius({ topLeft: 4, topRight: 16, bottomLeft: 16, bottomRight: 16 })
      .backgroundColor(Constants.COLOR_WHITE)
      .border({ width: 1, color: Constants.COLOR_BORDER, style: BorderStyle.Solid })
    }
    .width('100%')
    .justifyContent(FlexAlign.Start)
    .padding({ left: 16, right: 16, top: 6, bottom: 6 })
  }

  build() {
    Column() {
      // ---- Header ----
      Row() {
        // Back button
        Text('←')
          .fontSize(24)
          .fontColor(Constants.COLOR_TEXT_PRIMARY)
          .width(36).height(36)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            router.back();
          })

        // Title area
        Column() {
          Text('AI 小组手')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Constants.COLOR_TEXT_PRIMARY)
          Row() {
            Circle({ width: 6, height: 6 })
              .fill(Constants.COLOR_SUCCESS)
            Text('小智在线 · DeepSeek')
              .fontSize(11)
              .fontColor(Constants.COLOR_TEXT_SECONDARY)
              .margin({ left: 6 })
          }
          .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Center)
        .layoutWeight(1)

        // Clear button
        Text('清空')
          .fontSize(14)
          .fontColor(Constants.COLOR_TEXT_SECONDARY)
          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
          .onClick(() => {
            this.messages = [{
              role: 'assistant',
              content: `对话已清空，有什么可以帮你的？`,
              timestamp: Date.now()
            }];
          })
      }
      .width('100%')
      .height(56)
      .padding({ left: 12, right: 12 })
      .backgroundColor(Constants.COLOR_WHITE)

      Divider().height(1).color(Constants.COLOR_BORDER)

      // ---- Chat messages area ----
      Scroll(this.scroller) {
        Column() {
          // Quick suggestions (only show when no user messages yet)
          if (this.messages.length <= 1 && !this.isLoading) {
            Column() {
              Text('💡 你可以问我：')
                .fontSize(13)
                .fontColor(Constants.COLOR_TEXT_SECONDARY)
                .margin({ top: 20, bottom: 12 })

              Grid() {
                ForEach(this.quickSuggestions, (suggestion: string) => {
                  GridItem() {
                    Text(suggestion)
                      .fontSize(13)
                      .fontColor(Constants.COLOR_PRIMARY)
                      .padding({ left: 14, right: 14, top: 8, bottom: 8 })
                      .backgroundColor(Constants.COLOR_PRIMARY_LIGHT)
                      .borderRadius(16)
                      .onClick(() => {
                        this.onQuickSuggestion(suggestion);
                      })
                  }
                })
              }
              .columnsTemplate('1fr 1fr')
              .columnsGap(10)
              .rowsGap(10)
              .width('90%')
            }
            .width('100%')
            .alignItems(HorizontalAlign.Center)
          }

          // Message list
          ForEach(this.messages, (msg: ChatMessage, index: number) => {
            Column() {
              if (msg.role === 'assistant') {
                this.buildMessageBubble(msg, false)
              } else {
                this.buildMessageBubble(msg, true)
              }
            }
          }, (msg: ChatMessage, index: number) => `${msg.timestamp}_${index}`)

          // Loading indicator
          if (this.isLoading) {
            this.buildLoadingBubble()
          }

          // Bottom spacer
          Column().height(12)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
      }
      .scrollable(ScrollDirection.Vertical)
      .scrollBar(BarState.Off)
      .layoutWeight(1)
      .backgroundColor(Constants.COLOR_BG)
      .onTouch(() => { /* keep */ })

      // ---- Input area ----
      Column() {
        Divider().height(1).color(Constants.COLOR_BORDER)

        Row() {
          TextInput({ placeholder: '输入您的问题...', text: this.inputText })
            .fontSize(15)
            .backgroundColor(Constants.COLOR_BG)
            .borderRadius(20)
            .height(40)
            .layoutWeight(1)
            .padding({ left: 16, right: 16 })
            .border({ width: 0 })
            .onChange((value: string) => {
              this.inputText = value;
            })
            .onSubmit(() => {
              this.sendMessage();
            })

          // Send button
          Button() {
            Text('↑')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Constants.COLOR_WHITE)
          }
          .width(40).height(40)
          .borderRadius(20)
          .backgroundColor(
            this.inputText.trim() && !this.isLoading ?
            Constants.COLOR_PRIMARY : Constants.COLOR_DISABLED
          )
          .margin({ left: 10 })
          .enabled(this.inputText.trim().length > 0 && !this.isLoading)
          .onClick(() => {
            this.sendMessage();
          })
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 10, bottom: 10 })
        .backgroundColor(Constants.COLOR_WHITE)
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Constants.COLOR_BG)
  }
}
