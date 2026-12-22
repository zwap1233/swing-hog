#include <stdlib.h>
#include <verilated.h>
#include <verilated_vcd_c.h>

#include "Vswing.h"
#include "ram_axil.h"
#include "ctrl_axil.h"

void test_axil(ram_axil<Vswing>* axil);
void test_led_driver(Vswing* core, ram_axil<Vswing>* ram, ctrl_axil<Vswing>* ctrl);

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
	ram_axil<Vswing>* ram = new ram_axil<Vswing>(core);
	ctrl_axil<Vswing>* ctrl = new ctrl_axil<Vswing>(core);

	//test_axil(ram);
	test_led_driver(core, ram, ctrl);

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

	axil->readAndWrite_buf(0, 16*4, read_data, write_data, 16);

	printf("\nRead data:\n");
	print_buf(0, read_data, 16);

	uint32_t write_check_data[16];
	axil->read_buf(16*4, write_check_data, 16);

	printf("\nWrite check data:\n");
	print_buf(16, read_data, 16);

	printf("======================================================\n");

}

void test_led_driver(Vswing* core, ram_axil<Vswing>* ram, ctrl_axil<Vswing>* ctrl){
	
	printf("==================== TESTING LED DRIVER =====================\n");
	
	//load data
	for(int i = 0; i < 15; i++){
		ram->write(i, 0b1010101010101010101010101010101);
	}

	ctrl->write(0, 0b00000000000000110000000000000011); //start and enable the led driver
	
	for(int i = 0; i < 3600; i++) //3600 is enough to go through the column
		ram->tick();

	printf("======================================================\n");
}
