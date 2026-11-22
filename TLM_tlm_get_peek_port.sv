import uvm_pkg::*;
`include "uvm_macros.svh"

class my_producer extends uvm_component;
    `uvm_component_utils(my_producer)

    uvm_blocking_put_port #(my_txn) put_port;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        put_port = new("put_port", this);
    endfunction

    task run_phase(uvm_phase phase);
        my_txn tr;
        for (int i = 1; i <= 2; i++) begin
            tr = my_txn::type_id::create("tr");
            tr.data = i * 100; // Packet 1 = 100, Packet 2 = 200
            `uvm_info("PRODUCER", $sformatf("Putting data = %0d into FIFO at %0t", tr.data, $time), UVM_LOW)
            put_port.put(tr);  // Seedha FIFO mein chala jayega!
            #5ns;
        end
    endtask
endclass


class my_consumer extends uvm_component;
    `uvm_component_utils(my_consumer)

    uvm_get_peek_port #(my_txn) get_port;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        get_port = new("get_port", this);
    endfunction

    task run_phase(uvm_phase phase);
        my_txn tr;


        get_port.peek(tr);
        `uvm_info("CONSUMER", $sformatf("[PEEK] Saw data = %0d (Still inside FIFO!)", tr.data), UVM_LOW)

        get_port.get(tr);
        `uvm_info("CONSUMER", $sformatf("[GET] Removed data = %0d from FIFO", tr.data), UVM_LOW)

        if (get_port.try_get(tr)) begin
            `uvm_info("CONSUMER", $sformatf("[TRY_GET] Got data = %0d", tr.data), UVM_LOW)
        end else begin
            `uvm_warning("CONSUMER", "[TRY_GET] FIFO is EMPTY right now at 2ns! Did not wait!")
        end

        `uvm_info("CONSUMER", "Waiting for next packet using blocking get()...", UVM_LOW)
        get_port.get(tr);
        `uvm_info("CONSUMER", $sformatf("[GET] Finally received Packet 2 data = %0d at %0t!", tr.data, $time), UVM_LOW)
    endtask
endclass


class my_env extends uvm_env;
    `uvm_component_utils(my_env)

    my_producer prod;
    my_consumer cons;
    uvm_tlm_fifo #(my_txn) fifo; // UVM Readymade FIFO

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        prod = my_producer::type_id::create("prod", this);
        cons = my_consumer::type_id::create("cons", this);
        
        fifo = new("fifo", this, 4);
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        // Step 1: Producer ko FIFO ke input (put_export) se joda
        prod.put_port.connect(fifo.put_export);

        // Step 2: Consumer ko FIFO ke output (get_export) se joda
        cons.get_port.connect(fifo.get_export);
    endfunction
endclass
