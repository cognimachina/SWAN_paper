
main.elf:     file format elf32-littleriscv


Disassembly of section .text:

00000000 <__crt0_entry>:
   0:	000020b7          	lui	ra,0x2
   4:	80008093          	addi	ra,ra,-2048 # 1800 <__neorv32_ram_size+0x1400>
   8:	30009073          	csrw	mstatus,ra
   c:	00000097          	auipc	ra,0x0
  10:	13408093          	addi	ra,ra,308 # 140 <__crt0_trap_handler>
  14:	30509073          	csrw	mtvec,ra
  18:	30401073          	csrw	mie,zero

0000001c <__crt0_pointer_init>:
  1c:	80000217          	auipc	tp,0x80000
  20:	3e320213          	addi	tp,tp,995 # 800003ff <__crt0_ram_last>
  24:	ff027113          	andi	sp,tp,-16
  28:	80000197          	auipc	gp,0x80000
  2c:	7d818193          	addi	gp,gp,2008 # 80000800 <__global_pointer$>

00000030 <__crt0_reg_file_init>:
  30:	00000293          	li	t0,0
  34:	00000313          	li	t1,0
  38:	00000393          	li	t2,0
  3c:	00000413          	li	s0,0
  40:	00000493          	li	s1,0
  44:	00000813          	li	a6,0
  48:	00000893          	li	a7,0
  4c:	00000913          	li	s2,0
  50:	00000993          	li	s3,0
  54:	00000a13          	li	s4,0
  58:	00000a93          	li	s5,0
  5c:	00000b13          	li	s6,0
  60:	00000b93          	li	s7,0
  64:	00000c13          	li	s8,0
  68:	00000c93          	li	s9,0
  6c:	00000d13          	li	s10,0
  70:	00000d93          	li	s11,0
  74:	00000e13          	li	t3,0
  78:	00000e93          	li	t4,0
  7c:	00000f13          	li	t5,0
  80:	00000f93          	li	t6,0

00000084 <__crt0_copy_data>:
  84:	2e800593          	li	a1,744
  88:	80000617          	auipc	a2,0x80000
  8c:	f7860613          	addi	a2,a2,-136 # 80000000 <node_id>
  90:	80000697          	auipc	a3,0x80000
  94:	f7068693          	addi	a3,a3,-144 # 80000000 <node_id>
  98:	00c58e63          	beq	a1,a2,b4 <__crt0_clear_bss>

0000009c <__crt0_copy_data_loop>:
  9c:	00d65c63          	bge	a2,a3,b4 <__crt0_clear_bss>
  a0:	0005a703          	lw	a4,0(a1)
  a4:	00e62023          	sw	a4,0(a2)
  a8:	00458593          	addi	a1,a1,4
  ac:	00460613          	addi	a2,a2,4
  b0:	fedff06f          	j	9c <__crt0_copy_data_loop>

000000b4 <__crt0_clear_bss>:
  b4:	80000717          	auipc	a4,0x80000
  b8:	f4c70713          	addi	a4,a4,-180 # 80000000 <node_id>
  bc:	80418793          	addi	a5,gp,-2044 # 80000004 <__BSS_END__>

000000c0 <__crt0_clear_bss_loop>:
  c0:	00f75863          	bge	a4,a5,d0 <__crt0_call_constructors>
  c4:	00072023          	sw	zero,0(a4)
  c8:	00470713          	addi	a4,a4,4
  cc:	ff5ff06f          	j	c0 <__crt0_clear_bss_loop>

000000d0 <__crt0_call_constructors>:
  d0:	00000417          	auipc	s0,0x0
  d4:	21840413          	addi	s0,s0,536 # 2e8 <__etext>
  d8:	00000497          	auipc	s1,0x0
  dc:	21048493          	addi	s1,s1,528 # 2e8 <__etext>

000000e0 <__crt0_call_constructors_loop>:
  e0:	00945a63          	bge	s0,s1,f4 <__crt0_call_constructors_loop_end>
  e4:	00042083          	lw	ra,0(s0)
  e8:	000080e7          	jalr	ra
  ec:	00440413          	addi	s0,s0,4
  f0:	ff1ff06f          	j	e0 <__crt0_call_constructors_loop>

000000f4 <__crt0_call_constructors_loop_end>:
  f4:	00000513          	li	a0,0
  f8:	00000593          	li	a1,0
  fc:	084000ef          	jal	180 <main>

00000100 <__crt0_main_exit>:
 100:	30401073          	csrw	mie,zero
 104:	34051073          	csrw	mscratch,a0

00000108 <__crt0_call_destructors>:
 108:	00000417          	auipc	s0,0x0
 10c:	03840413          	addi	s0,s0,56 # 140 <__crt0_trap_handler>
 110:	30541073          	csrw	mtvec,s0
 114:	00000417          	auipc	s0,0x0
 118:	1d440413          	addi	s0,s0,468 # 2e8 <__etext>
 11c:	00000497          	auipc	s1,0x0
 120:	1cc48493          	addi	s1,s1,460 # 2e8 <__etext>

00000124 <__crt0_call_destructors_loop>:
 124:	00945a63          	bge	s0,s1,138 <__crt0_call_destructors_loop_end>
 128:	00042083          	lw	ra,0(s0)
 12c:	000080e7          	jalr	ra
 130:	00440413          	addi	s0,s0,4
 134:	ff1ff06f          	j	124 <__crt0_call_destructors_loop>

00000138 <__crt0_call_destructors_loop_end>:
 138:	10500073          	wfi
 13c:	ffdff06f          	j	138 <__crt0_call_destructors_loop_end>

00000140 <__crt0_trap_handler>:
 140:	34041073          	csrw	mscratch,s0
 144:	34202473          	csrr	s0,mcause
 148:	01f45413          	srli	s0,s0,0x1f
 14c:	02041663          	bnez	s0,178 <__crt0_trap_handler_end>
 150:	34102473          	csrr	s0,mepc
 154:	00440413          	addi	s0,s0,4
 158:	34141073          	csrw	mepc,s0
 15c:	34a02473          	csrr	s0,0x34a
 160:	00347413          	andi	s0,s0,3
 164:	ffd40413          	addi	s0,s0,-3
 168:	00040863          	beqz	s0,178 <__crt0_trap_handler_end>
 16c:	34102473          	csrr	s0,mepc
 170:	ffe40413          	addi	s0,s0,-2
 174:	34141073          	csrw	mepc,s0

00000178 <__crt0_trap_handler_end>:
 178:	34002473          	csrr	s0,mscratch
 17c:	30200073          	mret

00000180 <main>:

/**********************************************************************//**
 * MAIN Function*
 **************************************************************************/
//MAIN
int main(int argc, char *argv[]) {
 180:	ff010113          	addi	sp,sp,-16
 * @param[in] mask Bit mask (high-active) to set bits (uint32_t).
 **************************************************************************/
inline void __attribute__ ((always_inline)) neorv32_cpu_csr_set(const int csr_id, uint32_t mask) {

  uint32_t csr_data = mask;
  asm volatile ("csrs %[input_i], %[input_j]" :  : [input_i] "i" (csr_id), [input_j] "r" (csr_data));
 184:	000017b7          	lui	a5,0x1
 188:	00112623          	sw	ra,12(sp)
 18c:	80078793          	addi	a5,a5,-2048 # 800 <__neorv32_ram_size+0x400>
 190:	3047a073          	csrs	mie,a5
  *(xbus_wr_ccperbit) = CC_PER_BIT; //Setup CC_PER_BIT as required for serial 
 194:	800477b7          	lui	a5,0x80047
 198:	00300713          	li	a4,3
 19c:	00e7a023          	sw	a4,0(a5) # 80047000 <__global_pointer$+0x46800>
  *(xbus_wr_gbgcfg)   = ((DDLCK_DETECT_EN & 0x00000001u)<<31) | ((GBG_READEN_FORCE & 0x00000001u)<<30) | (DDLCK_DETECT_MSB_MUX & 0x00000007u);
 1a0:	400007b7          	lui	a5,0x40000
 1a4:	80049737          	lui	a4,0x80049
 1a8:	00478793          	addi	a5,a5,4 # 40000004 <__neorv32_rom_size+0x3fff8004>
 1ac:	00f72023          	sw	a5,0(a4) # 80049000 <__global_pointer$+0x48800>
  *(xbus_rd_mergeerrstatus); //error in serial
 1b0:	8004c7b7          	lui	a5,0x8004c
 1b4:	0007a783          	lw	a5,0(a5) # 8004c000 <__global_pointer$+0x4b800>
  *(xbus_wr_clkenintf) = CLK_INTF_ACTIVE_ALLON; //All interconnects (CLK is On) incl 2FF_force_clk
 1b8:	07f00713          	li	a4,127
 1bc:	800467b7          	lui	a5,0x80046
 1c0:	00e7a023          	sw	a4,0(a5) # 80046000 <__global_pointer$+0x45800>
  __asm__ volatile (
 1c4:	00000013          	nop
 1c8:	00000013          	nop
 1cc:	00000013          	nop
 1d0:	00000013          	nop
 1d4:	00000013          	nop
  node_id = *(xbus_rd_nodeid) & 0x00000FFF;
 1d8:	800487b7          	lui	a5,0x80048
 1dc:	0007a703          	lw	a4,0(a5) # 80048000 <__global_pointer$+0x47800>
 1e0:	000017b7          	lui	a5,0x1
 1e4:	fff78793          	addi	a5,a5,-1 # fff <__neorv32_ram_size+0xbff>
 1e8:	00f77733          	and	a4,a4,a5
 1ec:	800007b7          	lui	a5,0x80000
 1f0:	00e7a023          	sw	a4,0(a5) # 80000000 <node_id>
  
  //Common Code
  init_rv();
  
  //
  if(node_id == 0x00000100) //receiver
 1f4:	0007a683          	lw	a3,0(a5)
 1f8:	10000713          	li	a4,256
 1fc:	06e69a63          	bne	a3,a4,270 <main+0xf0>
  {
    uint32_t cnt = 0;

    //setup delta_field of packet
    *(xbus_wr_deltaaddrpkt) = DELTAADDR_PKT_R2L;
 200:	000017b7          	lui	a5,0x1
 204:	80045737          	lui	a4,0x80045
 208:	f0078793          	addi	a5,a5,-256 # f00 <__neorv32_ram_size+0xb00>
 20c:	00f72023          	sw	a5,0(a4) # 80045000 <__global_pointer$+0x44800>
      //neorv32_gpio_pin_set(1, 1);
      neorv32_cpu_sleep();
      //neorv32_gpio_pin_set(1, 0); //measure sleep exit/interrupt latency
      //read (as long as not empty fifo) - (this auto-clears the interrupt at end)
      while( (((*(xbus_rd_pefifostatus)) & 0x80000000)>>31) == 0x00000000 ) {
        dmem_ptr[cnt] = *(xbus_rd_pefifodata);
 210:	80000737          	lui	a4,0x80000
    uint32_t cnt = 0;
 214:	00000793          	li	a5,0
      while( (((*(xbus_rd_pefifostatus)) & 0x80000000)>>31) == 0x00000000 ) {
 218:	800425b7          	lui	a1,0x80042
        dmem_ptr[cnt] = *(xbus_rd_pefifodata);
 21c:	40070713          	addi	a4,a4,1024 # 80000400 <__crt0_ram_last+0x1>
 220:	80043537          	lui	a0,0x80043
    while(cnt<PKT_COUNT)
 224:	13f00613          	li	a2,319
 * @note The WFI (wait for interrupt) instruction will make the CPU halt until
 * any enabled interrupt source becomes pending.
 **************************************************************************/
inline void __attribute__ ((always_inline)) neorv32_cpu_sleep(void) {

  asm volatile ("wfi");
 228:	10500073          	wfi
      while( (((*(xbus_rd_pefifostatus)) & 0x80000000)>>31) == 0x00000000 ) {
 22c:	0005a683          	lw	a3,0(a1) # 80042000 <__global_pointer$+0x41800>
 230:	0206d463          	bgez	a3,258 <main+0xd8>
    while(cnt<PKT_COUNT)
 234:	fef67ae3          	bgeu	a2,a5,228 <main+0xa8>
  {
    //do nothing (other nodes)
  }
    
  //end flag (signal to test_bench that work done by RV)
  neorv32_gpio_pin_set(0, 1);
 238:	00100593          	li	a1,1
 23c:	00000513          	li	a0,0
 240:	074000ef          	jal	2b4 <neorv32_gpio_pin_set>
 244:	10500073          	wfi
    
  //sleep forever-
  neorv32_cpu_sleep();

 248:	00c12083          	lw	ra,12(sp)
 24c:	00000513          	li	a0,0
 250:	01010113          	addi	sp,sp,16
 254:	00008067          	ret
        dmem_ptr[cnt] = *(xbus_rd_pefifodata);
 258:	00052803          	lw	a6,0(a0) # 80043000 <__global_pointer$+0x42800>
 25c:	00279693          	slli	a3,a5,0x2
 260:	00e686b3          	add	a3,a3,a4
 264:	0106a023          	sw	a6,0(a3)
        cnt++;
 268:	00178793          	addi	a5,a5,1
 26c:	fc1ff06f          	j	22c <main+0xac>
  else if(node_id == 0x00000000) //sender
 270:	0007a783          	lw	a5,0(a5)
 274:	fc0792e3          	bnez	a5,238 <main+0xb8>
    *(xbus_wr_deltaaddrpkt) = DELTAADDR_PKT_L2R;
 278:	800457b7          	lui	a5,0x80045
 27c:	00e7a023          	sw	a4,0(a5) # 80045000 <__global_pointer$+0x44800>
 280:	800007b7          	lui	a5,0x80000
    for(uint32_t i=0; i < PKT_COUNT ; i++)
 284:	80001737          	lui	a4,0x80001
    *(xbus_wr_deltaaddrpkt) = DELTAADDR_PKT_L2R;
 288:	40078793          	addi	a5,a5,1024 # 80000400 <__crt0_ram_last+0x1>
      while( (((*(xbus_rd_routerfifostatus)) & 0x80000000)>>31) == 0x00000001 );
 28c:	800415b7          	lui	a1,0x80041
      *(xbus_wr_routerfifodata) = dmem_ptr[i]; //read Word from memory write to xbus
 290:	800446b7          	lui	a3,0x80044
    for(uint32_t i=0; i < PKT_COUNT ; i++)
 294:	90070713          	addi	a4,a4,-1792 # 80000900 <__global_pointer$+0x100>
      while( (((*(xbus_rd_routerfifostatus)) & 0x80000000)>>31) == 0x00000001 );
 298:	0005a603          	lw	a2,0(a1) # 80041000 <__global_pointer$+0x40800>
 29c:	fe064ee3          	bltz	a2,298 <main+0x118>
      *(xbus_wr_routerfifodata) = dmem_ptr[i]; //read Word from memory write to xbus
 2a0:	0007a603          	lw	a2,0(a5)
    for(uint32_t i=0; i < PKT_COUNT ; i++)
 2a4:	00478793          	addi	a5,a5,4
      *(xbus_wr_routerfifodata) = dmem_ptr[i]; //read Word from memory write to xbus
 2a8:	00c6a023          	sw	a2,0(a3) # 80044000 <__global_pointer$+0x43800>
    for(uint32_t i=0; i < PKT_COUNT ; i++)
 2ac:	fee796e3          	bne	a5,a4,298 <main+0x118>
 2b0:	f89ff06f          	j	238 <main+0xb8>

000002b4 <neorv32_gpio_pin_set>:
 * @param[in] pin Output pin number to be set (0..63).
 * @param[in] value Set pint high (1) or low (0).
 **************************************************************************/
void neorv32_gpio_pin_set(int pin, int value) {

  uint32_t mask = (uint32_t)(1 << (pin & 0x1f));
 2b4:	00100793          	li	a5,1
 2b8:	00a797b3          	sll	a5,a5,a0
  int lohi = (pin < 32) ? 0 : 1;
 2bc:	02052513          	slti	a0,a0,32
 2c0:	00154513          	xori	a0,a0,1

  if (value) {
 2c4:	00251513          	slli	a0,a0,0x2
    NEORV32_GPIO->OUTPUT[lohi] |= mask;
 2c8:	c0852703          	lw	a4,-1016(a0)
  if (value) {
 2cc:	00058863          	beqz	a1,2dc <neorv32_gpio_pin_set+0x28>
    NEORV32_GPIO->OUTPUT[lohi] |= mask;
 2d0:	00f767b3          	or	a5,a4,a5
  }
  else {
    NEORV32_GPIO->OUTPUT[lohi] &= ~mask;
 2d4:	c0f52423          	sw	a5,-1016(a0)
  }
}
 2d8:	00008067          	ret
    NEORV32_GPIO->OUTPUT[lohi] &= ~mask;
 2dc:	fff7c793          	not	a5,a5
 2e0:	00e7f7b3          	and	a5,a5,a4
 2e4:	ff1ff06f          	j	2d4 <neorv32_gpio_pin_set+0x20>
