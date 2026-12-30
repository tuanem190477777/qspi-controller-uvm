// One APB transfer. The register model is the normal way to reach a register;
// this sequence is for the FIFO windows and for illegal accesses.
class apb_access_seq extends uvm_sequence #(apb_item);

    `uvm_object_utils(apb_access_seq)

    bit [15:0] addr;
    bit        write;
    bit [31:0] data;
    bit [3:0]  strb = 4'hF;
    bit        slverr;

    function new(string name = "apb_access_seq");
        super.new(name);
    endfunction

    virtual task body();
        req = apb_item::type_id::create("req");
        start_item(req);
        if (!req.randomize() with { addr  == local::addr;
                                    write == local::write;
                                    data  == local::data;
                                    strb  == local::strb; })
            `uvm_error("APB_SEQ", "randomize failed")
        finish_item(req);
        data   = req.data;
        slverr = req.slverr;
    endtask

endclass
