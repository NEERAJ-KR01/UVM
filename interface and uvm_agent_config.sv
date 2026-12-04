`include "uvm_macros.svh"
import uvm_pkg::*;


interface my_if(input bit clk);
    logic       rst;
    logic       valid;
    logic [7:0] data;
endinterface

module my_dut(
    input  logic       clk,
    input  logic       rst,
    input  logic       valid,
    input  logic [7:0] data
);
    
endmodule


class my_sequence_item extends uvm_sequence_item;
    `uvm_object_utils(my_sequence_item)

    rand bit [7:0] data;

    function new(string name = "my_sequence_item");
        super.new(name);
    endfunction

endclass


class my_sequence extends uvm_sequence #(my_sequence_item);
    `uvm_object_utils(my_sequence)

    int num_txns = 10;   // default

    function new(string name = "my_sequence");
        super.new(name);
    endfunction

    task body();
        my_sequence_item tx;
        repeat (num_txns) begin
            tx = my_sequence_item::type_id::create("tx");
            start_item(tx);
            if (!tx.randomize())
                `uvm_error("SEQ", "Randomization failed")
            finish_item(tx);
        end
    endtask

endclass


class my_agent_config extends uvm_object;
    `uvm_object_utils(my_agent_config)

    virtual my_if vif;      
    int  data_width;
    int  num_txns;
    bit  checks_enable;

    function new(string name = "my_agent_config");
        super.new(name);
    endfunction

endclass


class my_driver extends uvm_driver #(my_sequence_item);
    `uvm_component_utils(my_driver)

    my_agent_config cfg;
    virtual my_if    vif;

    function new(string name = "my_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(my_agent_config)::get(this, "", "cfg", cfg))
            `uvm_fatal("CFG", "Driver config not found")

        if (!uvm_config_db#(virtual my_if)::get(this, "", "vif", vif))
            `uvm_fatal("VIF", "Driver VIF not found")

        `uvm_info("DRV",
            $sformatf("Driver: width=%0d, num_txns=%0d, checks=%0d",
                      cfg.data_width, cfg.num_txns, cfg.checks_enable),
            UVM_LOW)
    endfunction

    task run_phase(uvm_phase phase);
        my_sequence_item tx;

        vif.rst   <= 1;
        vif.valid <= 0;
        vif.data  <= 0;
        repeat (2) @(posedge vif.clk);
        vif.rst <= 0;
        @(posedge vif.clk);

        forever begin
            seq_item_port.get_next_item(tx);

            @(posedge vif.clk);
            vif.valid <= 1;
            vif.data  <= tx.data;

            @(posedge vif.clk);
            vif.valid <= 0;

            `uvm_info("DRV",
                $sformatf("Drove data=0x%02h", tx.data), UVM_HIGH)

            seq_item_port.item_done();
        end
    endtask

endclass


class my_monitor extends uvm_monitor;
    `uvm_component_utils(my_monitor)

    my_agent_config cfg;
    virtual my_if    vif;
    uvm_analysis_port #(my_sequence_item) ap;

    function new(string name = "my_monitor", uvm_component parent = null);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(my_agent_config)::get(this, "", "cfg", cfg))
            `uvm_fatal("CFG", "Monitor config not found")

        if (!uvm_config_db#(virtual my_if)::get(this, "", "vif", vif))
            `uvm_fatal("VIF", "Monitor VIF not found")

        `uvm_info("MON",
            $sformatf("Monitor: width=%0d", cfg.data_width),
            UVM_LOW)
    endfunction

    task run_phase(uvm_phase phase);
        my_sequence_item tx;

        forever begin
            @(posedge vif.clk);
            if (vif.valid && !vif.rst) begin
                tx = my_sequence_item::type_id::create("tx");
                tx.data = vif.data;

                `uvm_info("MON",
                    $sformatf("Observed data=0x%02h", tx.data), UVM_HIGH)

                ap.write(tx);
            end
        end
    endtask

endclass


class my_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(my_scoreboard)

    uvm_analysis_imp #(my_sequence_item, my_scoreboard) analysis_imp;
    int pass_count, fail_count;

    function new(string name = "my_scoreboard", uvm_component parent = null);
        super.new(name, parent);
        analysis_imp = new("analysis_imp", this);
        pass_count = 0;
        fail_count = 0;
    endfunction

    function void write(my_sequence_item tx);
        pass_count++;
        `uvm_info("SB",
            $sformatf("Received data=0x%02h", tx.data), UVM_HIGH)
    endfunction

    function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("SB",
            $sformatf("FINAL: pass=%0d, fail=%0d", pass_count, fail_count),
            UVM_LOW)
    endfunction

endclass


class my_agent extends uvm_agent;
    `uvm_component_utils(my_agent)

    my_agent_config cfg;
    my_driver       drv;
    my_monitor      mon;
    uvm_sequencer #(my_sequence_item) sqr;

    function new(string name = "my_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(my_agent_config)::get(this, "", "cfg", cfg))
            `uvm_fatal("CFG", "Agent config not found")

        `uvm_info("AGENT",
            $sformatf("Agent: num_txns=%0d", cfg.num_txns), UVM_LOW)

        drv = my_driver::type_id::create("drv", this);
        mon = my_monitor::type_id::create("mon", this);
        sqr = uvm_sequencer#(my_sequence_item)::type_id::create("sqr", this);

        uvm_config_db#(my_agent_config)::set(this, "drv", "cfg", cfg);
        uvm_config_db#(my_agent_config)::set(this, "mon", "cfg", cfg);
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        drv.seq_item_port.connect(sqr.seq_item_export);
    endfunction

endclass


class my_env extends uvm_env;
    `uvm_component_utils(my_env)

    my_agent      agent;
    my_scoreboard sb;

    function new(string name = "my_env", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        agent = my_agent::type_id::create("agent", this);
        sb    = my_scoreboard::type_id::create("sb", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        agent.mon.ap.connect(sb.analysis_imp);
    endfunction

endclass


class my_test extends uvm_test;
    `uvm_component_utils(my_test)

    my_env         env;
    my_agent_config cfg;

    function new(string name = "my_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        cfg = my_agent_config::type_id::create("cfg");
        cfg.data_width    = 8;
        cfg.num_txns      = 10;
        cfg.checks_enable = 1;

        uvm_config_db#(my_agent_config)::set(this, "env.agent", "cfg", cfg);

        env = my_env::type_id::create("env", this);
    endfunction

    task run_phase(uvm_phase phase);
        my_sequence seq;

        phase.raise_objection(this);

        seq = my_sequence::type_id::create("seq");
        seq.num_txns = cfg.num_txns;   
        seq.start(env.agent.sqr);

        #200ns;
        phase.drop_objection(this);
    endtask

endclass


module tb_top;

    bit clk = 0;
    always #5 clk = ~clk;

    my_if tb_if(clk);

    my_dut dut(
        .clk  (clk),
        .rst  (tb_if.rst),
        .valid(tb_if.valid),
        .data (tb_if.data)
    );

    initial begin
        uvm_config_db#(virtual my_if)::set(
            null, "uvm_test_top.env.agent.drv", "vif", tb_if
        );

        uvm_config_db#(virtual my_if)::set(
            null, "uvm_test_top.env.agent.mon", "vif", tb_if
        );


        run_test("my_test");
    end

endmodule
