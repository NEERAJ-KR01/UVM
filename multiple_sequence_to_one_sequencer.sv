`include "uvm_macros.svh"
interface dut_if(input logic clk);
     logic rst_n;
     logic valid;
     logic write;
  logic [7:0]data;
  logic [7:0]read_data;
endinterface
package pkg;
  import uvm_pkg::*;
class packet extends uvm_sequence_item;
  `uvm_object_utils_begin(packet)
  `uvm_field_int(write,UVM_ALL_ON)
  `uvm_fiels_int(read, UVM_ALL_ON)
  `uvm_object_utils_end
  rand bit[7:0]data;
  function new(string name =  "packet");
    super.new(name);
  endfunction
  class write_sequence extends uvm_sequence#(packet)
    `uvm_object_utils(write_Sequence)
    function new(string name = "write Sequence");
      super.new(name);
    endfunction  
    virtual task body();
           packet pkt;
      repeat(3)begin
                pkt = packet::type_id::create("pkt");

        start_item(pkt);
        if(!pkt.randomize() with {write == 1; data inside {[8'h10:8'h20]};};);
        
        `uvm_fatal("Rand", "Data not randomize")
        `uvm_info("write_seq", $sformatf("data:%0d", pkt.data))
        finish_item(pkt);
      end
    endtask
  endclass
  
  class read_sequence extends uvm_sequence;
    `uvm_object_utils(read_sequence)
    function new(string name = "read_Sequence");
      super.new(name);
    endfunction
    
    virtual task body();
      packet pkt
      repeat(3) begin
      pkt = packet::type_id::create("pkt");
        start_item(pkt);
        if(!pkt.randomize() with {write == 0; data inside {[8'h30:8'h40]};};);
        `uvm_fatal("Rand", "data not randomize")
        `uvm_info("read_seq", $sformatf("data:%0d",pkt.data))
        finish_item(pkt);
      end
    endtask
  endclass
  
  class my_Sequencer extends uvm_sequenceer#(packets);
    `uvm_component_utils(my_sequencer)
    function new(strng name = "my_sequencer");
      super.new(name);
    endfunction
  endclass
  
  class my_driver extends uvm_driver#(packet);
    `uvm_component_utils(my_driver)
      virtual dut_if vif;
    function new(string name = "my_driver", uvm_component parent = null);
      super.new(name,parent);
      endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      
      if(!uvm_config_db#(virtual dut_if)::get(this, "", "vif",vif))
        `uvm_fatal("Config", "Config not found")
        endfunction
        
        task run_phase(uvm_phase phase);
         packet pkt;
      wait(vif.rst == 1);
      
      forever begin
        
        seq_item_port.get_next_item(pkt);
        @(negedge vif.clk);
        
        vif.valid <=1'b1;
        vif.write <=pkt.write;
        vif.data <=pkt.data;
        
        @(posedge vif.clk);
        @(negedge vif.clk);
        if(req.write == 0)begin
          `uvm_info("Driver", $sformatf("Read data from dut:%0d",vif.data),UVM_MEDIUM)
        end
        vif.valid <=1'b0;
        
        seq_item_port.item_done();
      end
      endtask
      endclass
      
      class my_agent extends uvm_agent;
        `uvm_component_utils(my_agent)
          my_sequencer seq;
          my_driver drv;
        function new(string name = "my_agent", uvm_component parent = null);
          super.new(name,parent);
        endfunction
        function void build_phase(uvm_phase phase);
          super.build_phase(phase)
          seq = my_sequencer::type_id::create("seq", this);
          drv = my_driver::type_id::create("drv",this);
        endfunction
        
        function void connect_phase(uvm_phase phase);
          super.connect_phase(phase)
          drv.seq_item_port.connect(seq.seq_item_export);
        endfunction
      endclass
      
      class my_env extends uvm_env;
        `uvm_component_utils(my_env);
          my_agent agent;
        function new(string name = "my_env", uvm_component parent = null);
          super.new(name,parent);
        endfunction
        
        function void build_phase(uvm_phase phase);
          super.build_phase(phase)
          agent = my_agent::type_id::create("my_agent",this);
        endfunction
        
        class my_test extends uvm_test;
          `uvm_component_utils(my_test);
          my_env env;
          
          function new(string name = "my_test", uvm_component parent = null);
            super.new(name,parent);
          endfunction
          
          function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            env = my_env::type_id::create("env",this);
          endfunction
        
          task run_phase(uvm_phase phase);
              write_sequence wseq;
              read_sequence rseq;
            phase.raise_objection(this)
            wseq = write_sequence::type_id::create("wseq");
            rseq = read_sequence::type_id::create("rseq");
            
            fork
              wseq.start(env.agent.sequencer)
              rseq.start(env.agent.sequencer)
            join
            phase.drop_objection(this);
          endtask
        endclass
        endpackage
             
           
       
    
        
        
        
  
    
   
 
