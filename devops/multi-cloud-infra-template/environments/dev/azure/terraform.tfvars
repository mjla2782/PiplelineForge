environment          = "dev"
location             = "eastus2"
vnet_cidr            = "10.0.0.0/16"
vm_sku               = "Standard_DS2_v2"
vmss_instance_count  = 2
enable_autoscale     = true
autoscale_minimum_capacity = 1
autoscale_maximum_capacity = 4