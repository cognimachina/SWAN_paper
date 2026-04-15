// ================================================================================ //
// The NEORV32 RISC-V Processor - https://github.com/stnolting/neorv32              //
// Copyright (c) NEORV32 contributors.                                              //
// Copyright (c) 2020 - 2024 Stephan Nolting. All rights reserved.                  //
// Licensed under the BSD-3-Clause license, see LICENSE for details.                //
// SPDX-License-Identifier: BSD-3-Clause                                            //
// ================================================================================ //

/**********************************************************************//**
 * @file demo_blink_led/main.c
 * @author Sameed_Sohail
 * @brief SparkRV 2 Node Setup (Event Generator(SENDER) / Event Consumer (ECHO))
 **************************************************************************/
#include <neorv32.h>
#include <stdint.h>
#include <stdbool.h>
#include <float.h>
#include <math.h>

/**********************************************************************//**
 * Address Regions in Memory IMEM Size: 32KByte DMEM Size: 256KByte 
 * note: All addresses must be WORD_ALIGNED incl. XBUS (4 Byte Boundary)*
 **************************************************************************/
#define DMEM_USER_START_ADDR        0x80000400
#define DMEM_USER_END_ADDR          0x80040000 //XBUS_Start
//
#define PAR_READ_ROUTERFIFOSTATUS   0x00001000
#define PAR_READ_PEFIFOSTATUS       0x00002000
#define PAR_READ_PEFIFODATA         0x00003000
#define PAR_WRITE_ROUTERFIFODATA    0x00004000
#define PAR_WRITE_DELTAADDRPKT      0x00005000
#define PAR_WRITE_CLKENINTF         0x00006000
#define PAR_WRITE_CCPERBIT          0x00007000
#define PAR_READ_NODEID             0x00008000
#define PAR_WRITE_GBGCFG            0x00009000
#define PAR_READ_GBGFIFO_STATUS     0x0000A000
#define PAR_READ_GBGFIFO_DATA0      0x0000B000
#define PAR_READ_MERGEERRSTATUS     0x0000C000
//
#define CC_PER_BIT                  0x00000003u  //[2:0] '1','3-7'
//
#define DDLCK_DETECT_EN             0x00000001u  //Bit[0] '1'On '0'Off
#define GBG_READEN_FORCE            0x00000001u  //Bit[0] '1'On '0'Off  //either force it (drop pkts) or read from fifo(but unforce )

#define DDLCK_DETECT_MSB_MUX        0x00000004u  //Bit[2:0] '0' highest -> '7' lowest counter width 
//
#define PKT_COUNT                         1000  //1000 packets
#define DELTAADDR_PKT_L2R           0x00000100  //DeltaX=+1[11:8], DeltaY=+0[7:4], DeltaZ=+0[3:0]
#define DELTAADDR_PKT_R2L           0x00000F00  //DeltaX=-1[11:8], DeltaY=+0[7:4], DeltaZ=+0[3:0]
#define CLK_INTF_ACTIVE_ALLON       0x0000003F  //ForceRXclock[6],Down[5],Up[4],West[3],South[2],East[1],North[0]
//
/**********************************************************************//**
 * Pointers*
 **************************************************************************/
//Pointer Loc Storage
//volatile float* const dmem_ptr = (float*) (DMEM_USER_START_ADDR); //Pointer to all parameters
//volatile float* const xbus_ptr  = (float*) (DMEM_USER_END_ADDR); //Pointer to all parameters
volatile uint32_t* const dmem_ptr  = (uint32_t*) (DMEM_USER_START_ADDR+0u); //Pointer to all parameters
//volatile uint32_t* const xbus_ptr     = (uint32_t*) (DMEM_USER_END_ADDR); //Pointer to all parameters
//XBUX interface Router
volatile uint32_t* const xbus_rd_routerfifostatus   = (uint32_t*) (DMEM_USER_END_ADDR+PAR_READ_ROUTERFIFOSTATUS); 
volatile uint32_t* const xbus_rd_pefifostatus       = (uint32_t*) (DMEM_USER_END_ADDR+PAR_READ_PEFIFOSTATUS); 
volatile uint32_t* const xbus_rd_pefifodata         = (uint32_t*) (DMEM_USER_END_ADDR+PAR_READ_PEFIFODATA); 
volatile uint32_t* const xbus_wr_routerfifodata     = (uint32_t*) (DMEM_USER_END_ADDR+PAR_WRITE_ROUTERFIFODATA); 
volatile uint32_t* const xbus_wr_deltaaddrpkt       = (uint32_t*) (DMEM_USER_END_ADDR+PAR_WRITE_DELTAADDRPKT); 
volatile uint32_t* const xbus_wr_clkenintf          = (uint32_t*) (DMEM_USER_END_ADDR+PAR_WRITE_CLKENINTF);
volatile uint32_t* const xbus_wr_ccperbit           = (uint32_t*) (DMEM_USER_END_ADDR+PAR_WRITE_CCPERBIT);
volatile uint32_t* const xbus_rd_nodeid             = (uint32_t*) (DMEM_USER_END_ADDR+PAR_READ_NODEID);
volatile uint32_t* const xbus_wr_gbgcfg             = (uint32_t*) (DMEM_USER_END_ADDR+PAR_WRITE_GBGCFG);
volatile uint32_t* const xbus_rd_gbgfifostatus      = (uint32_t*) (DMEM_USER_END_ADDR+PAR_READ_GBGFIFO_STATUS);
volatile uint32_t* const xbus_rd_gbgfifodata0       = (uint32_t*) (DMEM_USER_END_ADDR+PAR_READ_GBGFIFO_DATA0);
volatile uint32_t* const xbus_rd_mergeerrstatus     = (uint32_t*) (DMEM_USER_END_ADDR+PAR_READ_MERGEERRSTATUS);
//
volatile static uint32_t node_id = 0; //
//
/**********************************************************************//**
 * Support Functions*
 **************************************************************************/

//
static inline uint32_t calc_delta(uint32_t dst){
  int8_t sx = (int8_t)((node_id >> 8) & 0x0F);
  int8_t sy = (int8_t)((node_id >> 4) & 0x0F);
  int8_t sz = (int8_t)((node_id >> 0) & 0x0F);
  //
  int8_t dx = (int8_t)((dst >> 8) & 0x0F);
  int8_t dy = (int8_t)((dst >> 4) & 0x0F);
  int8_t dz = (int8_t)((dst >> 0) & 0x0F);
  //
  int8_t ddx = (int8_t)(dx - sx);
  int8_t ddy = (int8_t)(dy - sy);
  int8_t ddz = (int8_t)(dz - sz);
  //
  return ( (((uint32_t) (ddx & 0x0Fu))<< 8) | (((uint32_t) (ddy & 0x0Fu))<< 4) | ((uint32_t) (ddz & 0x0Fu)) );
  // 
}

//Delay function (doesnt work wih delay less than 100cc bcz of FIFO read)
static inline void delay_cc(uint32_t cc) {
  if(!cc) {
    return;
  }
  uint32_t start    = neorv32_cpu_get_cycle();
  uint32_t deadline = start + cc;
  
  //read fifo once per check
  do{
    // if( (((*(xbus_rd_pefifostatus)) & 0x80000000u)>>31) == 0x00000000u ) {
    //   //read one word from FIFO to remove backpressure by local
    //   *(xbus_rd_pefifodata);
    // }
  } while( (int32_t)(neorv32_cpu_get_cycle() - deadline) < 0 );
}
//
static inline void delay_5_cycles(void) {
  __asm__ volatile (
    ".rept 5\n"
    "nop\n"
    ".endr\n"
  );
}

//
static inline void init_rv()
{
  //setup external interrupt (handled by the trap handler-default)
  neorv32_cpu_csr_set(CSR_MIE, (1 << CSR_MIE_MEIE));
  //
  *(xbus_wr_ccperbit) = CC_PER_BIT; //Setup CC_PER_BIT as required
  *(xbus_wr_gbgcfg)   = ((DDLCK_DETECT_EN & 0x00000001u)<<31) | ((GBG_READEN_FORCE & 0x00000001u)<<30) | (DDLCK_DETECT_MSB_MUX & 0x00000007u);
  //
  //*(xbus_rd_gbgfifostatus);
  *(xbus_rd_mergeerrstatus); //error in serial
  //
  *(xbus_wr_clkenintf) = CLK_INTF_ACTIVE_ALLON; //All interconnects (CLK is On) incl 2FF_force_clk
  //wait for all to receive
  delay_5_cycles();
  //Read Node ID
  node_id = *(xbus_rd_nodeid) & 0x00000FFF;
  //
}

/**********************************************************************//**
 * MAIN Function*
 **************************************************************************/
//MAIN
int main(int argc, char *argv[]) {
  
    //Common Code
    init_rv();
    
    //
    neorv32_gpio_pin_set(4, 1);

    uint32_t rx_cnt = 0;
    uint32_t temp_store = 0;

    //ECHO
    if(node_id == 0x00000100) 
    {
        *(xbus_wr_deltaaddrpkt) = DELTAADDR_PKT_R2L;
        
        while(1) 
        {
            //
            neorv32_cpu_sleep();
            //wake upon interrupt
            neorv32_gpio_pin_set(3, 1);
            //
            while( (((*(xbus_rd_pefifostatus)) & 0x80000000)>>31) == 0x00000000u ) {
                //*(((uint32_t*) dmem_ptr)+cnt) = *(xbus_rd_pefifodata);
                dmem_ptr[rx_cnt % 65000] = *(xbus_rd_pefifodata);
                
                //wait for here if FULL
                while( (((*(xbus_rd_routerfifostatus)) & 0x80000000)>>31) == 0x00000001u );
                //write to Xbus (cast to float has no effect on CC)
                *(xbus_wr_routerfifodata) =  dmem_ptr[rx_cnt % 65000]; //read Word from memory write to xbus
                
                //
                rx_cnt++;
                
                //activity
                neorv32_gpio_pin_set(3, 0);

            }   
        }
    
    }
    else if(node_id == 0x00000000) //sender
    {
        *(xbus_wr_deltaaddrpkt) = DELTAADDR_PKT_L2R;
        
        //read X loc from memory
        for(uint32_t i=0; i < PKT_COUNT ; i++)
        {
            temp_store = dmem_ptr[i % 65000]; //read Word from memory write to xbus
            //wait for ready (not full)
          
            while( (((*(xbus_rd_routerfifostatus)) & 0x80000000)>>31) == 0x00000001 );
            //write to Xbus (cast to float has no effect on CC)
            *(xbus_wr_routerfifodata) = temp_store; 
        
            //
            neorv32_cpu_sleep();
            //wake on interrupt
            //
            while( (((*(xbus_rd_pefifostatus)) & 0x80000000)>>31) == 0x00000000u ) 
            {
                //
                if( temp_store == *(xbus_rd_pefifodata) ) 
                {

                }
                else 
                {
                    //
                    neorv32_gpio_pin_set(2, 1);

                    while(1); //stuck here
                }
            }
        }
    
    }       
    else
    {
      neorv32_gpio_pin_set(1, 1);
      //do nothing (other nodes)
    }
    
    //end flag
    neorv32_gpio_pin_set(0, 1);

    //sleep forever-
    neorv32_cpu_sleep();

}