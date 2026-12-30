// Passive. It does not know the SPI mode: it stores both edges and leaves the
// choice of the sampling edge to the scoreboard.
class spi_flash_monitor extends uvm_monitor;

    `uvm_component_utils(spi_flash_monitor)

    virtual spi_flash_if                vif;
    uvm_analysis_port #(spi_frame_item) ap;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual spi_flash_if)::get(this, "", "vif", vif))
            `uvm_fatal("SPI_MON", "virtual interface not set")
    endfunction

    virtual task run_phase(uvm_phase phase);
        spi_frame_item frame;
        realtime       last_rise = 0;
        forever begin
            @(negedge vif.cs_n);
            frame = spi_frame_item::type_id::create("frame");
            frame.t_fall     = $realtime;
            frame.t_high     = (last_rise == 0) ? 0 : $realtime - last_rise;
            frame.idle_level = vif.sclk;
            forever begin
                @(vif.sclk or posedge vif.cs_n);
                if (vif.cs_n)
                    break;
                frame.edge_time.push_back($realtime);
                frame.edge_level.push_back(vif.sclk);
                frame.edge_bus.push_back(vif.bus);
                frame.edge_oe.push_back(vif.ctl_oe);
            end
            frame.t_rise = $realtime;
            last_rise    = $realtime;
            ap.write(frame);
        end
    endtask

endclass
