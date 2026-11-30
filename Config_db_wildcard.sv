class my_agent_config extends uvm_object;
  `uvm_object_utils(my_agent_config)
    
     int data_a
     int data_b;
  bit  status_a;
   bit status_b;
  function new(string name= "my_agent_config");
    super.new(name);
  endfunction
endclass

class my_test extends uvm_test;
  `uvm_component_utils(my_test)
    
      my_env;
   my_agent_config cfg;
  
  function new(string name = "my_test", uvm_component parent = null);
    super.new(name,parent);
  endfunction
  
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cfg = my_agent_config::type_id::create("cfg");
    
       cfg.data_a =20;
       cfg.data_b=40;
       cfg.status_a=1;
       cfg.status_b=1;
      
    env = my_env::type_id::create("env",this);
    uvm_config_db #(my_config_db)::set(this,"env.agent","cfg",cfg);
  endfunction
endclass

class my_agent extends uvm_agent;
  `uvm_component_utils(my_agent)
    
   my_monitor mon;
   my_driver driv;
  my_agent_config cfg;
  
  function new(string name = "my_agent", uvm_component parent=null);
    super.new(name,parent);
  endfunction
  
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
       
    if(!uvm_config_db #(uvm_config_db)::get(this,"","cfg",cfg))
      `uvm_fatal("Agent", "Config_db not found")
      
      mon = my_monitor::type_id::create("mon",this);
    driv = my_driver::type_id::create("driv",this);
    // set config to monitor
    uvm_config_db #(my_config_db)::set(this,"mon","cfg",cfg)
    // set config to driver
    uvm_config_db #(my_config_db)::set(this,"driv","cfg",cfg)
  endfunction
endclass

class my_driver extends uvm_driver #(my_sequence_item);
  `uvm_component_utils(my_driver)
  
  my_agent_config;
    
  function new(string name = "my_driver", uvm_component parent = null);
    super.new(name,parent);
  endfunction
  
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(my_agent_config)::get(this,"","cfg",cfg))
      `uvm_fatal("Driver", "Config_db not found")
      
      $display("data_a:%0d",cfg.data_a);
    $display("status_a:%0d",cfg.status);
  endfunction
  
endclass

class my_monitor extends uvm_monitor;
  `uvm_component_utils(my_monitor)
   
     my_agent_config cfg;
  function new(string name = "my_monitor", uvm_component parent = null);
    super.new(name,parent);
  endfunction
  
  function void build_phase(uvm_phase phase);
    super.build_phase(phase)  
      
    if(!uvm_config_db #(my_agent_config)::get(this,"","cfg",cfg))
      `uvm_fatal("Monitor", "Config_db not found")
      
      $display("data_b:%0d",cfg.data_b)
      $display("status:%0d",cfg.status_b);
  endfunction 
endclass

  
  
  
  
    
   
