/**
 * DeepSeek AI API Service
 * Handles chat completions via DeepSeek V4 Pro (OpenAI-compatible API)
 */
import { http } from '@kit.NetworkKit';
import { Constants } from '../common/Constants';
import {
  DeepSeekRequest,
  DeepSeekResponse,
  DeepSeekMessage,
  ChatMessage,
  HttpResult,
  AiResponseData,
  DeepSeekErrorBody
} from '../model/DataModels';

export class AiService {
  private static httpClient: http.HttpRequest | null = null;

  private static getClient(): http.HttpRequest {
    if (!AiService.httpClient) {
      AiService.httpClient = http.createHttp();
    }
    return AiService.httpClient;
  }

  /**
   * Send a single chat message and get AI response (non-streaming)
   * @param userMessage - user's input text
   * @param history - previous conversation messages (optional)
   * @returns AI reply string, or empty string on failure
   */
  static async chat(
    userMessage: string,
    history?: ChatMessage[]
  ): Promise<HttpResult> {
    try {
      // Build messages array: system prompt + history + current user message
      const messages: DeepSeekMessage[] = [];

      // System prompt
      messages.push({
        role: 'system',
        content: Constants.AI_SYSTEM_PROMPT
      });

      // Conversation history (last 10 messages to keep context manageable)
      if (history && history.length > 0) {
        const recentHistory = history.slice(-10);
        for (const msg of recentHistory) {
          messages.push({
            role: msg.role === 'assistant' ? 'assistant' : 'user',
            content: msg.content
          });
        }
      }

      // Current user message
      messages.push({
        role: 'user',
        content: userMessage
      });

      // Build request body
      const body: DeepSeekRequest = {
        model: Constants.DEEPSEEK_MODEL,
        messages: messages,
        stream: false,
        temperature: 0.7,
        max_tokens: 800
      };

      const client = AiService.getClient();
      const response = await client.request(Constants.DEEPSEEK_API_URL, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${Constants.DEEPSEEK_API_KEY}`
        },
        extraData: JSON.stringify(body),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 30000,
        readTimeout: 60000
      });

      if (response.responseCode === 200) {
        const data = JSON.parse(response.result as string) as DeepSeekResponse;
        if (data.choices && data.choices.length > 0) {
          const aiContent: string = data.choices[0].message.content || '';
          const responseData: AiResponseData = { content: aiContent };
          const successResult: HttpResult = { success: true, data: responseData as object };
          return successResult;
        }
        const emptyResult: HttpResult = {
          success: false,
          error: 'AI 未返回有效回复'
        };
        return emptyResult;
      }

      // Handle rate limits / server errors
      const errorBody = response.result as string;
      let errorMsg = `AI 服务异常 (${response.responseCode})`;
      try {
        const errData: DeepSeekErrorBody = JSON.parse(errorBody) as DeepSeekErrorBody;
        if (errData.error && errData.error.message) {
          errorMsg = errData.error.message;
        }
      } catch (e) { /* use default error */ }

      const failResult: HttpResult = { success: false, error: errorMsg };
      return failResult;
    } catch (err) {
      const errorResult: HttpResult = {
        success: false,
        error: `网络连接失败: ${JSON.stringify(err)}`
      };
      return errorResult;
    }
  }

  /**
   * Quick context-aware helper: answer with app context
   * Wraps chat() with a pre-built context about the current locker state
   */
  static async chatWithContext(
    userMessage: string,
    contextInfo: string,
    history?: ChatMessage[]
  ): Promise<HttpResult> {
    const contextualMessage = `[当前状态] ${contextInfo}\n[用户问题] ${userMessage}`;
    return await AiService.chat(contextualMessage, history);
  }
}
