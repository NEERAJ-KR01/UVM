`include "uvm_macros.svh"
package factory_final_pkg;
  import uvm_pkg::*;
  class packet extends uvm_sequence_item;
    rand bit [7:0] data;
    `uvm_object_utils(packet)
    function new(string name = "packet");
      super.new(name);
    endfunction
  endclass
  class normal_packet extends packet;
    `uvm_object_utils(normal_packet)
    constraint normal_c {data == 8'hAA; }
    function new(string name = "normal_packet");
      super.new(name);
    endfunction
  endclass
  class error_packet extends packet;
    `uvm_object_utils(error_packet)
    constraint error_c {data == 8'hFF; }
    function new(string name = "error_packet");
      super.new(name);
    endfunction
  endclass
  class factory_final_test extends uvm_test;
    `uvm_component_utils(factory_final_test)
    packet pkt1;
    packet pkt2;
    function new(string name = "factory_final_test",
                 uvm_component parent = null);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      packet::type_id::set_type_override( normal_packet::get_type());
      packet::type_id::set_inst_override( error_packet::get_type(), "uvm_test_top.pkt1");
    endfunction
    function void end_of_elaboration_phase( uvm_phase phase);
      super.end_of_elaboration_phase(phase);
      `uvm_info("FACTORY_DEBUG","Factory Configuration",UVM_LOW)
     uvm_factory::get().print();
    endfunction
    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      pkt1 = packet::type_id::create("pkt1", null, get_full_name());
      if (pkt1 == null)
        `uvm_fatal("DEBUG", "pkt1 creation failed")
      if (!pkt1.randomize())
  `uvm_fatal("RAND", "pkt1 randomization failed")
      `uvm_info("DEBUG",$sformatf("pkt1 Type = %s",pkt1.get_type_name()), UVM_LOW)
      `uvm_info("DEBUG",$sformatf("pkt1 Data = %0h", pkt1.data),UVM_LOW)pkt2 = packet::type_id::create("pkt2",null,get_full_name());
      if (pkt2 == null)
        `uvm_fatal("DEBUG", "pkt2 creation failed")
      if (!pkt2.randomize())
        `uvm_fatal("RAND", "pkt2 randomization failed")
      `uvm_info("DEBUG",$sformatf("pkt2 Type = %s", pkt2.get_type_name()),UVM_LOW)
      `uvm_info("DEBUG",$sformatf("pkt2 Data = %0h",pkt2.data), UVM_LOW)
      phase.drop_objection(this);
    endtask
  endclass
endpackage

module top;
  import uvm_pkg::*;
  import factory_final_pkg::*;
  initial begin
    run_test("factory_final_test");
  end
endmodule
