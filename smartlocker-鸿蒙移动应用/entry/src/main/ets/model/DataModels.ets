/**
 * Data models for SmartPickup application
 * All nested object types must be explicitly named interfaces (ArkTS strict mode)
 */

// ---- Token / Auth ----

export interface TokenDomainName {
  name: string;
}

export interface TokenDomainId {
  id: string;
}

export interface TokenUser {
  domain: TokenDomainName;
  name: string;
  password: string;
}

export interface TokenPassword {
  user: TokenUser;
}

export interface TokenIdentity {
  methods: string[];
  password: TokenPassword;
}

export interface TokenScope {
  domain: TokenDomainId;
}

export interface TokenAuth {
  identity: TokenIdentity;
  scope: TokenScope;
}

export interface TokenAuthBody {
  auth: TokenAuth;
}

export interface TokenResult {
  token: string;
  expiresAt: string;
}

// ---- Device Shadow ----

export interface DeviceShadowProperty {
  temperature: string;
  humidity: string;
  door_status: string;
  compartment_id: string;
  occupied: string;
  order_id: string;
  order_status: string;
  store_duration: string;
  code: string;
}

export interface DeviceShadowReported {
  properties: DeviceShadowProperty;
  event_time: string;
}

export interface DeviceShadowDesired {
  properties: Record<string, string> | null;
  event_time: string | null;
}

export interface DeviceShadowService {
  service_id: string;
  desired: DeviceShadowDesired;
  reported: DeviceShadowReported;
  version: number;
}

export interface DeviceShadowResponse {
  device_id: string;
  shadow: DeviceShadowService[];
}

// ---- Commands ----

export interface CommandParas {
  code?: string | number;
  result?: string;
}

export interface CommandRequest {
  service_id: string;
  command_name: string;
  paras: CommandParas;
}

export interface CommandResponseInner {
  result_code: number;
  response_name: string;
  paras: CommandParas;
}

export interface CommandResponse {
  command_id: string;
  response: CommandResponseInner;
}

// ---- Records ----

export interface DepositRecord {
  id: string;
  type: string;
  phoneTail: string;
  code: string;
  timestamp: number;
  status: string;
  compartmentId: string;
  orderId: string;
  storeDuration: string;
}

// ---- HTTP ----

export interface HttpResult {
  success: boolean;
  data?: object;
  error?: string;
}

// ---- Navigation ----

export interface NavParams {
  role: string;
}

// ---- AI Chat ----

export interface ChatMessage {
  role: 'system' | 'user' | 'assistant';
  content: string;
  timestamp: number;
}

export interface DeepSeekMessage {
  role: string;
  content: string;
}

export interface DeepSeekRequest {
  model: string;
  messages: DeepSeekMessage[];
  stream: boolean;
  temperature?: number;
  max_tokens?: number;
}

export interface DeepSeekChoice {
  index: number;
  message: DeepSeekMessage;
  finish_reason: string;
}

export interface DeepSeekUsage {
  prompt_tokens: number;
  completion_tokens: number;
  total_tokens: number;
}

export interface DeepSeekResponse {
  id: string;
  object: string;
  created: number;
  model: string;
  choices: DeepSeekChoice[];
  usage?: DeepSeekUsage;
}

export interface AiResponseData {
  content: string;
}

export interface DeepSeekErrorDetail {
  message: string;
  type: string;
  code: string;
}

export interface DeepSeekErrorBody {
  error: DeepSeekErrorDetail;
}
