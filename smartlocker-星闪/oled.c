#include "oled.h"
#include "cmsis_os2.h"
#include "oledfont.h"
#include "stdlib.h"

// 引入 I2C 接口
#include "iot_errno.h"
#include "iot_i2c.h"
#include <stdio.h>

// =================== 配置 ===================
#define OLED_I2C_IDX 1     // 使用 I2C1
#define OLED_I2C_ADDR 0x3D // 7-bit I2C 地址（
// ==========================================

// 显存：128列 x 8页
u8 OLED_GRAM[128][8];

// 通过平台 I2C 发送一个字节

/***************************************************************
 * 函数名称: OLED_WR_Byte
 * 说    明: I2C 发送一个字节
 * 参    数: u8 dat, u8 mode - dat: 要发送的数据，
    mode: 数据/命令标志
 * 返 回 值: 无
 ***************************************************************/
void OLED_WR_Byte(u8 dat, u8 mode)
{
    uint8_t buf[2];
    // 0x00: command, 0x40: data
    buf[0] = (mode == OLED_DATA) ? 0x40 : 0x00; 
    buf[1] = dat;

    uint32_t ret = IoTI2cWrite(OLED_I2C_IDX, OLED_I2C_ADDR, buf, 2);
    if (ret != IOT_SUCCESS)
    {
        printf("OLED I2C Write failed: %08X\n", ret);
    }
}

/***************************************************************
 * 函数名称: OLED_Init
 * 说    明: OLED 初始化 -发送OLED初始化序列
 * 参    数: 无
 * 返 回 值: 无
 ***************************************************************/
void OLED_Init(void)
{
    osDelay(10); // 上电后至少等待 100ms

    OLED_WR_Byte(0xAE, OLED_CMD); // Display OFF

    OLED_WR_Byte(0x02, OLED_CMD); // Set Lower Column Address (0x00~0x0F)
    OLED_WR_Byte(0x10, OLED_CMD); // Set Higher Column Address (0x10~0x1F) => start at column 0

    OLED_WR_Byte(0x40, OLED_CMD); // Set Display Start Line (0x40 + 0 = line 0)

    OLED_WR_Byte(0xB0, OLED_CMD); // Set Page Address (Page 0, can be 0xB0~0xB7)

    OLED_WR_Byte(0x81, OLED_CMD); // Set Contrast Control
    OLED_WR_Byte(0xCF, OLED_CMD); // Contrast value = 0xCF

    OLED_WR_Byte(0xA1, OLED_CMD); // Segment Remap: Column 127 -> SEG0 (mirror horizontally)

    OLED_WR_Byte(0xA6, OLED_CMD); // Normal Display (not inverse)

    OLED_WR_Byte(0xA8, OLED_CMD); // Set Multiplex Ratio
    OLED_WR_Byte(0x3F, OLED_CMD); // MUX = 64 (duty 1/64)

    OLED_WR_Byte(0xAD, OLED_CMD); // Set Charge Pump Enable
    OLED_WR_Byte(0x8B, OLED_CMD); // 0x8B: Enable charge pump, use internal VCC

    OLED_WR_Byte(0x33, OLED_CMD); // Set VPP (for charge pump): 0x33 → ~9V

    OLED_WR_Byte(0xC8, OLED_CMD); // COM Output Scan Direction: COM[N-1] to COM0 (flip vertically)

    OLED_WR_Byte(0xD3, OLED_CMD); // Set Display Offset
    OLED_WR_Byte(0x00, OLED_CMD); // No offset

    OLED_WR_Byte(0xD5, OLED_CMD); // Set Oscillator Frequency / Clock Divide
    OLED_WR_Byte(0x80, OLED_CMD); // Default frequency

    OLED_WR_Byte(0xD9, OLED_CMD); // Set Pre-charge Period
    OLED_WR_Byte(0x1F, OLED_CMD); // Phase1=1 DCLK, Phase2=15 DCLK (0x1F = 1+15)

    OLED_WR_Byte(0xDA, OLED_CMD); // Set COM Pins Hardware Configuration
    OLED_WR_Byte(0x12, OLED_CMD); // Alternative pin config, disable left/right remap

    OLED_WR_Byte(0xDB, OLED_CMD); // Set VCOMH Deselect Level
    OLED_WR_Byte(0x40, OLED_CMD); // 0.77 * VCC

    OLED_Clear(); // Clear display buffer and update

    OLED_WR_Byte(0xAF, OLED_CMD); // Display ON
}

/***************************************************************
 * 函数名称: OLED_ColorTurn
 * 说    明: OLED 颜色翻转函数
 * 参    数: u8 i - 0: 正常显示，1: 反相显示
 * 返 回 值: 无
 ***************************************************************/
void OLED_ColorTurn(u8 i)
{
    OLED_WR_Byte((i == 0) ? 0xA6 : 0xA7, OLED_CMD);
}

/***************************************************************
 * 函数名称: OLED_DisplayTurn
 * 说    明: OLED 屏幕翻转函数
 * 参    数: u8 i - 0: 正常显示，1: 反转显示
 * 返 回 值: 无
 ***************************************************************/
void OLED_DisplayTurn(u8 i)
{
    if (i == 0)
    {
        OLED_WR_Byte(0xC8, OLED_CMD); // COM 扫描方向：从下到上
        OLED_WR_Byte(0xA1, OLED_CMD); // SEG 映射：正常
    }
    else
    {
        OLED_WR_Byte(0xC0, OLED_CMD); // COM 扫描方向：从上到下
        OLED_WR_Byte(0xA0, OLED_CMD); // SEG 映射：反转
    }
}

/***************************************************************
 * 函数名称: OLED_DisPlay_On
 * 说    明: OLED 显示开启函数
 * 参    数: 无
 * 返 回 值: 无
 ***************************************************************/
void OLED_DisPlay_On(void)
{
    OLED_WR_Byte(0x8D, OLED_CMD);
    OLED_WR_Byte(0x14, OLED_DATA);
    OLED_WR_Byte(0xAF, OLED_CMD);
}

/***************************************************************
 * 函数名称: OLED_DisPlay_Off
 * 说    明: OLED 显示关闭函数
 * 参    数: 无
 * 返 回 值: 无
 ***************************************************************/
void OLED_DisPlay_Off(void)
{
    OLED_WR_Byte(0x8D, OLED_CMD);
    OLED_WR_Byte(0x10, OLED_DATA);
    OLED_WR_Byte(0xAE, OLED_CMD);
}

/***************************************************************
 * 函数名称: OLED_Refresh
 * 说    明: OLED 刷新显存到OLED
 * 参    数: 无
 * 返 回 值: 无
 ***************************************************************/
void OLED_Refresh(void)
{
    u8 i, n;
    for (i = 0; i < 8; i++)
    {
        OLED_WR_Byte(0xB0 + i, OLED_CMD); // 设置行起始地址
        OLED_WR_Byte(0x02, OLED_CMD);     // 设置低列起始地址
        OLED_WR_Byte(0x10, OLED_CMD);     // 设置高列起始地址

        // 发送整页数据（128列）
        uint8_t buf[129]; // 1字节控制位 + 128字节数据
        buf[0] = 0x40;    // 数据模式
        for (n = 0; n < 128; n++)
        {
            buf[n + 1] = OLED_GRAM[n][i]; // 从显存取数据
        }
        IoTI2cWrite(OLED_I2C_IDX, OLED_I2C_ADDR, buf, 129);
    }
}

/***************************************************************
 * 函数名称: OLED_Clear
 * 说    明: OLED 清屏函数
 * 参    数: 无
 * 返 回 值: 无
 ***************************************************************/
void OLED_Clear(void)
{
    for (u8 i = 0; i < 8; i++)
    {
        for (u8 n = 0; n < 128; n++)
        {
            OLED_GRAM[n][i] = 0;
        }
    }
    OLED_Refresh();
}

/***************************************************************
 * 函数名称: OLED_DrawPoint
 * 说    明: OLED 画点函数
 * 参    数: u8 x, u8 y - 坐标，u8 t - 1: 画点，0: 清点
 * 返 回 值: 无
 ***************************************************************/
void OLED_DrawPoint(u8 x, u8 y, u8 t)
{
    if (x >= 128 || y >= 64)
        return; // 新增边界检查，更健壮
    u8 page = y / 8;
    u8 bit = y % 8;
    u8 mask = 1 << bit;

    if (t)
    {
        OLED_GRAM[x][page] |= mask; // 置位：点亮像素
    }
    else
    {
        // 清除像素：与第一段逻辑一致（先取反、置位、再取反，等价于 &= ~mask）
        OLED_GRAM[x][page] = ~OLED_GRAM[x][page];
        OLED_GRAM[x][page] |= mask;
        OLED_GRAM[x][page] = ~OLED_GRAM[x][page];
    }
}

/***************************************************************
 * 函数名称: OLED_DrawLine
 * 说    明: OLED 画线函数
 * 参    数: u8 x1, u8 y1, u8 x2, u8 y2 - 起始和结束坐标，u8 mode - 1: 画线，0: 清线
 * 返 回 值: 无
 ***************************************************************/
void OLED_DrawLine(u8 x1, u8 y1, u8 x2, u8 y2, u8 mode)
{
    int dx = x2 - x1;
    int dy = y2 - y1;
    int incx = (dx > 0) ? 1 : (dx < 0 ? -1 : 0);
    int incy = (dy > 0) ? 1 : (dy < 0 ? -1 : 0);
    dx = dx < 0 ? -dx : dx;
    dy = dy < 0 ? -dy : dy;

    int x = x1, y = y1;
    if (dx >= dy)
    {
        int e = -dx;
        for (int i = 0; i <= dx; i++)
        {
            OLED_DrawPoint(x, y, mode);
            x += incx;
            e += 2 * dy;
            if (e >= 0)
            {
                y += incy;
                e -= 2 * dx;
            }
        }
    }
    else
    {
        int e = -dy;
        for (int i = 0; i <= dy; i++)
        {
            OLED_DrawPoint(x, y, mode);
            y += incy;
            e += 2 * dx;
            if (e >= 0)
            {
                x += incx;
                e -= 2 * dy;
            }
        }
    }
}

/***************************************************************
 * 函数名称: OLED_DrawCircle
 * 说    明: OLED 画圆函数
 * 参    数: u8 x, u8 y - 圆心坐标，u8 r - 半径
 * 返 回 值: 无
 ***************************************************************/
void OLED_DrawCircle(u8 x, u8 y, u8 r)
{
    int a = 0, b = r;
    while (a <= b)
    {
        OLED_DrawPoint(x + a, y + b, 1);
        OLED_DrawPoint(x + b, y + a, 1);
        OLED_DrawPoint(x - a, y + b, 1);
        OLED_DrawPoint(x - b, y + a, 1);
        OLED_DrawPoint(x + a, y - b, 1);
        OLED_DrawPoint(x + b, y - a, 1);
        OLED_DrawPoint(x - a, y - b, 1);
        OLED_DrawPoint(x - b, y - a, 1);
        a++;
        if (a * a + b * b > r * r)
        {
            b--;
        }
    }
}

/***************************************************************
 * 函数名称: OLED_DrawChar
 * 说    明: OLED 显示字符函数
 * 参    数: u8 x, u8 y - 坐标，u8 chr - 字符，u8 size1 - 字体大小，u8 mode 是否反显
 * 返 回 值: 无
 ***************************************************************/
void OLED_ShowChar(u8 x, u8 y, u8 chr, u8 size1, u8 mode)
{
    if (x >= 128 || y >= 64)
        return;
    u8 x0 = x, y0 = y;
    u8 chr1 = chr - ' ';
    u8 size2;

    if (size1 == 8)
    {
        size2 = 6;
    }
    else
    {
        size2 = (size1 / 8 + ((size1 % 8) ? 1 : 0)) * (size1 / 2);
    }

    for (u8 i = 0; i < size2; i++)
    {
        u8 temp;
        if (size1 == 8)
        {
            temp = asc2_0806[chr1][i];
        }
        else if (size1 == 12)
        {
            temp = asc2_1206[chr1][i];
        }
        else if (size1 == 16)
        {
            temp = asc2_1608[chr1][i];
        }
        else if (size1 == 24)
        {
            temp = asc2_2412[chr1][i];
        }
        else
        {
            return;
        }

        for (u8 m = 0; m < 8; m++)
        {
            if (temp & 0x01)
            {
                OLED_DrawPoint(x, y, mode);
            }
            else
            {
                OLED_DrawPoint(x, y, !mode);
            }
            temp >>= 1;
            y++;
            if (y >= 64)
                break;
        }
        x++;
        if (x >= 128)
            break;
        if ((size1 != 8) && ((x - x0) == size1 / 2))
        {
            x = x0;
            y0 += 8;
            if (y0 >= 64)
                break;
        }
        y = y0;
    }
}

/***************************************************************
 * 函数名称: OLED_ShowString
 * 说    明: OLED 显示字符串函数
 * 参    数: u8 x, u8 y - 坐标，u8 *chr - 字符串指针，u8 size1 - 字体大小，u8 mode 是否反显
 * 返 回 值: 无
 ***************************************************************/
void OLED_ShowString(u8 x, u8 y, u8 *chr, u8 size1, u8 mode)
{
    while ((*chr >= ' ') && (*chr <= '~'))
    {
        OLED_ShowChar(x, y, *chr, size1, mode);
        if (size1 == 8)
        {
            x += 6;
        }
        else
        {
            x += size1 / 2;
        }
        if (x >= 128)
            break;
        chr++;
    }
}

/***************************************************************
 * 函数名称: OLED_Pow
 * 说    明: OLED 求幂函数
 * 参    数: u8 m, u8 n - 底数和指数
 * 返 回 值: 无
 ***************************************************************/
u32 OLED_Pow(u8 m, u8 n)
{
    u32 result = 1;
    while (n--)
    {
        result *= m;
    }
    return result;
}

/***************************************************************
 * 函数名称: OLED_ShowNum
 * 说    明: OLED 显示数字函数
 * 参    数: u8 x, u8 y - 坐标，u32 num - 数字，u8 len - 位数，u8 size1 - 字体大小，u8 mode 是否反显
 * 返 回 值: 无
 ***************************************************************/
void OLED_ShowNum(u8 x, u8 y, u32 num, u8 len, u8 size1, u8 mode)
{
    u8 m = (size1 == 8) ? 2 : 0;
    for (u8 t = 0; t < len; t++)
    {
        u8 digit = (num / OLED_Pow(10, len - t - 1)) % 10;
        OLED_ShowChar(x + (size1 / 2 + m) * t, y, '0' + digit, size1, mode);
    }
}



/*****************************************************************************
 * @name       :void OLED_ShowFont16(u8 x,u8 y,u8 *s,u8 mode)
 * @date       :2018-08-27 
 * @function   :Display a single 16x16 Chinese character
 * @parameters :x:the bebinning x coordinate of the Chinese character
                y:the bebinning y coordinate of the Chinese character
								s:the start address of the Chinese character
								mode:0-white background and black character
								     1-black background and white character
 * @retvalue   :None
******************************************************************************/ 
void OLED_ShowFont16(u8 x,u8 y,u8 *s,u8 mode)
{
	u8 i,j,k,tmp;
	u16 num;
	num = sizeof(cfont16)/sizeof(typFNT_GB16);
	int find=0;

  	for(i=0;i<num;i++)
	{
		if( (cfont16[i].Index[0]==*s)
		&&(cfont16[i].Index[1]==*(s+1))
		&&(cfont16[i].Index[2]==*(s+2)) ){
			find = 1;
			for(j=0;j<32;j++)
			{
				if(mode){
					tmp = cfont16[i].Msk[j];
				}else{
					tmp = ~(cfont16[i].Msk[j]);
				}
				
				for(k=0;k<8;k++)
				{
					if(tmp&(0x80>>k)){
						OLED_DrawPoint(x+(j%2)*8+k, y+j/2,1);
					}else					{
						OLED_DrawPoint(x+(j%2)*8+k, y+j/2,0);
					}
				}
			}	
			break;
		}
	}

	OLED_Refresh();

}

/*****************************************************************************
 * @name       :void OLED_ShowFont24(u8 x,u8 y,u8 *s,u8 mode)
 * @date       :2018-08-27 
 * @function   :Display a single 24x24 Chinese character
 * @parameters :x:the bebinning x coordinate of the Chinese character
                y:the bebinning y coordinate of the Chinese character
								s:the start address of the Chinese character
								mode:0-white background and black character
								     1-black background and white character
 * @retvalue   :None
******************************************************************************/ 
void OLED_ShowFont24(u8 x,u8 y,u8 *s,u8 mode)
{
	u8 i,j,k,tmp;
	u16 num;
	num = sizeof(cfont24)/sizeof(typFNT_GB24);
  for(i=0;i<num;i++)
	{
		if((cfont24[i].Index[0]==*s)&&(cfont24[i].Index[1]==*(s+1))&&(cfont24[i].Index[2]==*(s+2)))
		{
			for(j=0;j<72;j++)
			{
				if(mode)
				{
					tmp = cfont24[i].Msk[j];
				}
				else
				{
					tmp = ~(cfont24[i].Msk[j]);
				}
				for(k=0;k<8;k++)
				{
					if(tmp&(0x80>>k))
					{
						OLED_DrawPoint(x+(j%3)*8+k, y+j/3,1);
					}
					else
					{
						OLED_DrawPoint(x+(j%3)*8+k, y+j/3,0);
					}
				}
			}	
			break;
		}	
	}
	OLED_Refresh();
}

/*****************************************************************************
 * @name       :void OLED_ShowFont32(u8 x,u8 y,u8 *s,u8 mode)
 * @date       :2018-08-27 
 * @function   :Display a single 32x32 Chinese character
 * @parameters :x:the bebinning x coordinate of the Chinese character
                y:the bebinning y coordinate of the Chinese character
								s:the start address of the Chinese character
								mode:0-white background and black character
								     1-black background and white character
 * @retvalue   :None
******************************************************************************/ 
void OLED_ShowFont32(u8 x,u8 y,u8 *s,u8 mode)
{
	u8 i,j,k,tmp;
	u16 num;
	num = sizeof(cfont32)/sizeof(typFNT_GB32);
  for(i=0;i<num;i++)
	{
		if((cfont32[i].Index[0]==*s)&&(cfont32[i].Index[1]==*(s+1)))
		{
			for(j=0;j<128;j++)
			{
				if(mode)
				{
					tmp = cfont32[i].Msk[j];
				}
				else
				{
					tmp = ~(cfont32[i].Msk[j]);
				}
				for(k=0;k<8;k++)
				{
					if(tmp&(0x80>>k))
					{
						OLED_DrawPoint(x+(j%4)*8+k, y+j/4,1);
					}
					else
					{
						OLED_DrawPoint(x+(j%4)*8+k, y+j/4,0);
					}
				}
			}	
			break;
		}	
	}
	OLED_Refresh();
}

/*****************************************************************************
 * @name       :void OLED_ShowChinese(u8 x,u8 y,u8 hsize,u8 *str,u8 mode)
 * @date       :2018-08-27 
 * @function   :Display Chinese strings
 * @parameters :x:the bebinning x coordinate of the Chinese strings
                y:the bebinning y coordinate of the Chinese strings
								size:the size of Chinese strings
								str:the start address of the Chinese strings
								mode:0-white background and black character
								     1-black background and white character
 * @retvalue   :None
******************************************************************************/	   		   
void OLED_ShowChinese(u8 x,u8 y,u8 hsize,u8 *str,u8 mode)
{
	//find the string end char
	while(*str!='\0')
	{
		//font size 
		if(hsize == 16)
		{
			OLED_ShowFont16(x,y,str,mode);
		}
		else if(hsize == 24)
		{
			OLED_ShowFont24(x,y,str,mode);
		}
		else if(hsize == 32)
		{
			OLED_ShowFont32(x,y,str,mode);
		}
		else
		{
			return;
		}
		x+=hsize;
		// check for new line
		if(x>(WIDTH-hsize))
		{
			x=0;
			y+=hsize;
		}
		//for next chinese char
		str += 3;
	}			
}

/*****************************************************************************
 * @name       :void GUI_DrawBMP(u8 x,u8 y,u8 width, u8 height, u8 BMP[], u8 mode)
 * @date       :2018-08-27 
 * @function   :Display a BMP monochromatic picture
 * @parameters :x:the bebinning x coordinate of the BMP monochromatic picture
                y:the bebinning y coordinate of the BMP monochromatic picture
								width:the width of BMP monochromatic picture
								height:the height of BMP monochromatic picture
								BMP:the start address of BMP monochromatic picture array
								mode:0-white background and black character
								     1-black background and white character								
 * @retvalue   :None
******************************************************************************/ 
void OLED_ShowPicture(u8 x,u8 y,u8 width, u8 height, u8 BMP[], u8 mode)
{ 	
 u8 i,j,k;
 u8 tmp;
 for(i=0;i<height;i++)
 {
		for(j=0;j<(width+7)/8;j++)
		{
		    if(mode)
				{
					tmp = BMP[i*((width+7)/8)+j];
				}
				else
				{
					tmp = ~BMP[i*((width+7)/8)+j];
				}
				for(k=0;k<8;k++)
				{
					if(tmp&(0x80>>k))
					{
						OLED_DrawPoint(x+j*8+k, y+i,1);
					}
					else
					{
						OLED_DrawPoint(x+j*8+k, y+i,0);
					}
				}
		}
 } 
  OLED_Refresh();
}
