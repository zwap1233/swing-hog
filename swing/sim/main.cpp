#include <stdlib.h>
#include <verilated.h>
#include <verilated_vcd_c.h>

#include "Vswing.h"
#include "ctrl_axil.h"
#include "ram_axil.h"

void test_axil(ram_axil<Vswing>* axil);
void test_led_driver(Testbench<Vswing>* tb, ram_axil<Vswing>* ram, ctrl_axil<Vswing>* ctrl);

void print_buf(uint32_t addr, uint32_t* data, int len) {
	printf("============ 0x%x ===========\n", addr);

	int i = 0;
	while (i < len) {
		for (int j = 0; j < 8 && i < len; j++) {
			printf("0x%x ", data[i]);
			i++;
		}

		printf("\n");
	}

	printf("=============================\n");
}

int main(int argc, char** argv, char** env) {
	Verilated::commandArgs(argc, argv);
	Verilated::traceEverOn(true);

	Vswing* core = new Vswing();
	Testbench<Vswing>* tb = new Testbench<Vswing>(core);

	ram_axil<Vswing>* ram = new ram_axil<Vswing>(tb);
	ctrl_axil<Vswing>* ctrl = new ctrl_axil<Vswing>(tb);

	// test_axil(ram);
	test_led_driver(tb, ram, ctrl);

	return EXIT_SUCCESS;
}

void test_axil(ram_axil<Vswing>* axil) {
	printf("==================== TESTING AXIL =====================\n");

	uint32_t read_data[16];
	uint32_t write_data[16];
	for (int i = 0; i < 16; i++) write_data[i] = (i + 3) << 24 | (i + 2) << 16 | (i + 1) << 8 | i;

	printf("\nWrite data:\n");
	print_buf(0, write_data, 16);

	axil->write_buf(0, write_data, 16);

	axil->readAndWrite_buf(0, 16 * 4, read_data, write_data, 16);

	printf("\nRead data:\n");
	print_buf(0, read_data, 16);

	uint32_t write_check_data[16];
	axil->read_buf(16 * 4, write_check_data, 16);

	printf("\nWrite check data:\n");
	print_buf(16, read_data, 16);

	printf("======================================================\n");
}

void test_led_driver(Testbench<Vswing>* tb, ram_axil<Vswing>* ram, ctrl_axil<Vswing>* ctrl) {
	printf("==================== TESTING LED DRIVER =====================\n");

	// load data
	for (int i = 0; i < 15; i++) {
		if (i % 2)
			ram->write(i << 2, 0xffffffff);
		else
			ram->write(i << 2, 0x0);
	}

	ctrl->write(0x0, 0b00000000000000000000000000000011);  // start and enable the led driver

	for (int i = 0; i < 60; i++)  // Run for 60 cycles so it got started
		tb->tick();

	ctrl->write(0x0, 0b00000000000000000000000000000000);  // Disable led driver.

	for (int i = 0; i < 20; i++)  // Run for 60 cycles so it got started
		tb->tick();

	ctrl->write(0x0, 0b00000000000000000000000000000011);  // start and enable the led driver

	for (int i = 0; i < 8000+(16*24*120); i++)  // 3600 cycles to finish
		tb->tick();

	printf("======================================================\n");
}
