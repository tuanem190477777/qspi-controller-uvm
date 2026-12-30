typedef enum {FLASH_MODEL, GENERIC_DEVICE} spi_device_e;

class spi_flash_cfg extends uvm_object;

    `uvm_object_utils(spi_flash_cfg)

    // FLASH_MODEL decodes commands. GENERIC_DEVICE answers with random data on
    // every line that the controller does not drive.
    spi_device_e device    = FLASH_MODEL;
    bit          cpol      = 0;
    bit          cpha      = 0;
    bit          lsb_first = 0;
    realtime     t_out     = 1ns;       // clock edge to output
    realtime     t_prog    = 2us;       // page program time
    realtime     t_erase   = 4us;       // erase time
    bit [23:0]   jedec_id  = 24'hC22018;

    function new(string name = "spi_flash_cfg");
        super.new(name);
    endfunction

endclass
