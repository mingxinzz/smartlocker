#ifndef __OLED_H
#define __OLED_H

#include "stdint.h"

#define WIDTH 128
#define HEIGHT 64

// 数据类型重定义
typedef uint8_t u8;
typedef uint16_t u16;
typedef uint32_t u32;

// OLED 操作模式
#define OLED_CMD 0
#define OLED_DATA 1

// 显存声明（128列 x 8页）
extern u8 OLED_GRAM[128][8];

// 基础函数
void OLED_Init(void);
void OLED_WR_Byte(u8 dat, u8 mode);
void OLED_Refresh(void);
void OLED_Clear(void);

// 显示控制
void OLED_DisPlay_On(void);
void OLED_DisPlay_Off(void);
void OLED_ColorTurn(u8 i);   // 0: 正常, 1: 反显
void OLED_DisplayTurn(u8 i); // 0: 正常方向, 1: 旋转180°

// 绘图函数
void OLED_DrawPoint(u8 x, u8 y, u8 t); // t=1 填充, t=0 清空
void OLED_DrawLine(u8 x1, u8 y1, u8 x2, u8 y2, u8 mode);
void OLED_DrawCircle(u8 x, u8 y, u8 r);

// 文本显示
void OLED_ShowChar(u8 x, u8 y, u8 chr, u8 size1, u8 mode);
void OLED_ShowString(u8 x, u8 y, u8 *chr, u8 size1, u8 mode);
void OLED_ShowNum(u8 x, u8 y, u32 num, u8 len, u8 size1, u8 mode);
void OLED_ShowChinese(u8 x,u8 y,u8 hsize,u8 *str,u8 mode);

// 图片显示
void OLED_ShowPicture(u8 x, u8 y, u8 sizex, u8 sizey, u8 BMP[], u8 mode);

// 辅助函数
u32 OLED_Pow(u8 m, u8 n);

#endif