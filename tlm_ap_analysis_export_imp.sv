class my_txn extends uvm_sequence_item;
    `uvm_object_utils(my_txn)
    bit [7:0] a, b, sum;
    function new(string name = "my_txn");
        super.new(name);
    endfunction
endclass

class my_monitor extends uvm_monitor;
    `uvm_component_utils(my_monitor)
    uvm_analysis_port #(my_txn) ap;
    
    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction 
    task run_phase(uvm_phase phase);
        my_txn tr;
        forever begin
            #10;
            tr = my_txn::type_id::create("tr");
            tr.a = $urandom_range(0,15);
            tr.b = $urandom_range(0,15);
            tr.sum = tr.a + tr.b;
            ap.write(tr);
        end
    endtask
endclass

class my_agent extends uvm_agent;
    `uvm_component_utils(my_agent)
    my_monitor mon;
  
    uvm_analysis_export #(my_txn) analysis_export;
    
    function new(string name, uvm_component parent);
        super.new(name, parent);
        analysis_export = new("analysis_export", this);
    endfunction   
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        mon = my_monitor::type_id::create("mon", this);
    endfunction
    
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        mon.ap.connect(analysis_export);
    endfunction
endclass

class my_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(my_scoreboard)
    uvm_analysis_imp #(my_txn, my_scoreboard) analysis_imp;
    
    function new(string name, uvm_component parent);
        super.new(name, parent);
        analysis_imp = new("analysis_imp", this);
    endfunction
    
    function void write(my_txn tr);
        if (tr.sum == tr.a + tr.b)
            `uvm_info("SB", $sformatf("PASS a=%0d b=%0d sum=%0d", tr.a, tr.b, tr.sum), UVM_LOW)
        else
            `uvm_error("SB", "FAIL")
    endfunction
endclass

class my_env extends uvm_env;
    `uvm_component_utils(my_env)
    my_agent agent;
    my_scoreboard sb;   
    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction
    
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        agent = my_agent::type_id::create("agent", this);
        sb    = my_scoreboard::type_id::create("sb", this);
    endfunction
    
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        agent.analysis_export.connect(sb.analysis_imp);
    endfunction
endclass
