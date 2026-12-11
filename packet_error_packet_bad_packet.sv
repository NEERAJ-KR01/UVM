
`include "uvm_macros.svh"
import uvm_pkg::*;

class packet extends uvm_sequence_item;
  `uvm_object_utils(packet)
  rand bit [7:0] data;
  function new(string name = "packet");
    super.new(name);
  endfunction
endclass

class error_packet extends packet;
  `uvm_object_utils(error_packet)
  function new(string name = "error_packet");
    super.new(name);
 endfunction
  constraint c1 {
    data == 8'hFF;}
endclass

class bad_packet extends packet;
  `uvm_object_utils(bad_packet)
  function new(string name = "bad_packet");
    super.new(name);
  endfunction
  constraint c2 {
    data == 8'h00; }
endclass

class my_sequencer extends uvm_sequencer #(packet);
  `uvm_component_utils(my_sequencer)
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
endclass

class my_driver extends uvm_driver #(packet);
  `uvm_component_utils(my_driver)
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  virtual task run_phase(uvm_phase phase);
    packet req;
    forever begin
      seq_item_port.get_next_item(req);
      $display("--------------------------------");
      $display("Driver      : %s", get_full_name());
      $display("Object Type : %s", req.get_type_name());
      $display("Data        : %02h", req.data);
      $display("--------------------------------");
      seq_item_port.item_done();
    end
  endtask
endclass

class my_agent extends uvm_agent;
  `uvm_component_utils(my_agent)
  my_sequencer sequencer;
  my_driver driver;
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sequencer = my_sequencer::type_id::create(
      "sequencer", this);
    driver = my_driver::type_id::create(
      "driver", this);
  endfunction
  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    driver.seq_item_port.connect(
      sequencer.seq_item_export );
  endfunction
endclass

class my_env extends uvm_env;
  `uvm_component_utils(my_env)
  my_agent agent1;
  my_agent agent2;
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent1 = my_agent::type_id::create("agent1", this);
    agent2 = my_agent::type_id::create("agent2", this);
  endfunction
endclass

class my_sequence extends uvm_sequence #(packet);
  `uvm_object_utils(my_sequence)
  packet req;
  function new(string name = "my_sequence");
    super.new(name);
  endfunction
  virtual task body();
    req = packet::type_id::create(
      "req", null, get_full_name());
    start_item(req);
    if (!req.randomize())
      `uvm_fatal("RAND", "Randomization failed")
    finish_item(req);
  endtask
endclass

class my_test extends uvm_test;
  `uvm_component_utils(my_test)
 my_env env;
  my_sequence seq1;
  my_sequence seq2;
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    // GLOBAL TYPE OVERRIDE
    packet::type_id::set_type_override(
      bad_packet::get_type() );
    // SPECIFIC INSTANCE OVERRIDE
    packet::type_id::set_inst_override(
      error_packet::get_type(),
      "uvm_test_top.env.agent2.sequencer.seq2.req");
    env = my_env::type_id::create("env", this);
  endfunction

  virtual task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    seq1 = my_sequence::type_id::create("seq1");
    seq2 = my_sequence::type_id::create("seq2");
    fork
      seq1.start(env.agent1.sequencer);
      seq2.start(env.agent2.sequencer);
    join
    phase.drop_objection(this);
  endtask
endclass

module tb_top;

  initial begin
    run_test("my_test");
  end

endmodule
