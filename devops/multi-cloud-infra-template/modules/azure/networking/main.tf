terraform {
  required_version = ">= 1.8"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

# ──────────────────────────────────────────────
# Azure Networking Module
# Virtual Network with public/private/database subnets,
# NAT Gateway, Network Security Groups with Flow Logs,
# and Service Endpoints
# ──────────────────────────────────────────────

locals {
  # Subnet CIDR calculations
  public_subnet_cidr   = cidrsubnet(var.vnet_cidr, 8, 0)
  private_subnet_cidr  = cidrsubnet(var.vnet_cidr, 8, 10)
  database_subnet_cidr = cidrsubnet(var.vnet_cidr, 8, 20)

  common_tags = merge(var.tags, {
    Environment = var.environment
    ManagedBy   = "terraform"
    Module      = "azure/networking"
  })
}

# ─── Resource Group ───────────────────────────
resource "azurerm_resource_group" "this" {
  name     = "${var.environment}-rg"
  location = var.location

  tags = local.common_tags
}

# ─── Virtual Network ──────────────────────────
resource "azurerm_virtual_network" "this" {
  name                = "${var.environment}-vnet"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  address_space       = [var.vnet_cidr]

  tags = local.common_tags
}

# ─── Public Subnet ────────────────────────────
resource "azurerm_subnet" "public" {
  name                 = "${var.environment}-public-subnet"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [local.public_subnet_cidr]
}

# ─── Private Subnet ───────────────────────────
resource "azurerm_subnet" "private" {
  name                 = "${var.environment}-private-subnet"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [local.private_subnet_cidr]
}

# ─── Database Subnet ──────────────────────────
resource "azurerm_subnet" "database" {
  name                 = "${var.environment}-database-subnet"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [local.database_subnet_cidr]

  # Delegate for Azure Database services
  delegation {
    name = "databases"
    service_delegation {
      name = "Microsoft.DBforPostgreSQL/flexibleServers"
    }
  }
}

# ─── Public IP for NAT Gateway ────────────────
resource "azurerm_public_ip" "nat" {
  name                = "${var.environment}-nat-pip"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = local.common_tags
}

# ─── NAT Gateway ──────────────────────────────
resource "azurerm_nat_gateway" "this" {
  name                = "${var.environment}-nat-gateway"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  sku_name            = "Standard"
  idle_timeout_in_minutes = 10

  tags = local.common_tags
}

resource "azurerm_nat_gateway_public_ip_association" "this" {
  nat_gateway_id       = azurerm_nat_gateway.this.id
  public_ip_address_id = azurerm_public_ip.nat.id
}

resource "azurerm_subnet_nat_gateway_association" "private" {
  subnet_id      = azurerm_subnet.private.id
  nat_gateway_id = azurerm_nat_gateway.this.id
}

resource "azurerm_subnet_nat_gateway_association" "database" {
  subnet_id      = azurerm_subnet.database.id
  nat_gateway_id = azurerm_nat_gateway.this.id
}

# ─── Network Security Groups ──────────────────
resource "azurerm_network_security_group" "public" {
  name                = "${var.environment}-public-nsg"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name

  security_rule {
    name                       = "AllowHTTPInbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowHTTPSInbound"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowSSHFromVNet"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "*"
  }

  tags = local.common_tags
}

resource "azurerm_network_security_group" "private" {
  name                = "${var.environment}-private-nsg"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name

  security_rule {
    name                       = "AllowInternalVNet"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "DenyAllInbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = local.common_tags
}

resource "azurerm_network_security_group" "database" {
  name                = "${var.environment}-database-nsg"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name

  security_rule {
    name                       = "AllowPostgreSQLFromVNet"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "5432"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowMySQLFromVNet"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3306"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "DenyAllInbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = local.common_tags
}

# ─── Subnet-NSG Associations ──────────────────
resource "azurerm_subnet_network_security_group_association" "public" {
  subnet_id                 = azurerm_subnet.public.id
  network_security_group_id = azurerm_network_security_group.public.id
}

resource "azurerm_subnet_network_security_group_association" "private" {
  subnet_id                 = azurerm_subnet.private.id
  network_security_group_id = azurerm_network_security_group.private.id
}

resource "azurerm_subnet_network_security_group_association" "database" {
  subnet_id                 = azurerm_subnet.database.id
  network_security_group_id = azurerm_network_security_group.database.id
}

# ─── NSG Flow Logs ────────────────────────────
resource "azurerm_network_watcher" "this" {
  count = var.enable_flow_logs ? 1 : 0

  name                = "${var.environment}-network-watcher"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name

  tags = local.common_tags
}

resource "azurerm_storage_account" "flow_logs" {
  count = var.enable_flow_logs ? 1 : 0

  name                     = "${replace(var.environment, "-", "")}flowlogs${substr(md5(var.environment), 0, 4)}"
  location                 = azurerm_resource_group.this.location
  resource_group_name      = azurerm_resource_group.this.name
  account_tier             = "Standard"
  account_replication_type = "LRS"

  tags = local.common_tags
}

resource "azurerm_network_watcher_flow_log" "public" {
  count = var.enable_flow_logs ? 1 : 0

  network_watcher_name = azurerm_network_watcher.this[0].name
  resource_group_name  = azurerm_resource_group.this.name

  name                         = "${var.environment}-public-nsg-flow-log"
  network_security_group_id    = azurerm_network_security_group.public.id
  storage_account_id           = azurerm_storage_account.flow_logs[0].id
  enabled                      = true
  version                      = 2

  retention_policy {
    enabled = true
    days    = var.flow_logs_retention_days
  }

  traffic_analytics {
    enabled               = true
    interval_in_minutes   = 10
    workspace_id          = azurerm_log_analytics_workspace.flow_logs[0].workspace_id
    workspace_region      = azurerm_log_analytics_workspace.flow_logs[0].location
    workspace_resource_id = azurerm_log_analytics_workspace.flow_logs[0].id
  }
}

resource "azurerm_network_watcher_flow_log" "private" {
  count = var.enable_flow_logs ? 1 : 0

  network_watcher_name = azurerm_network_watcher.this[0].name
  resource_group_name  = azurerm_resource_group.this.name

  name                         = "${var.environment}-private-nsg-flow-log"
  network_security_group_id    = azurerm_network_security_group.private.id
  storage_account_id           = azurerm_storage_account.flow_logs[0].id
  enabled                      = true
  version                      = 2

  retention_policy {
    enabled = true
    days    = var.flow_logs_retention_days
  }

  traffic_analytics {
    enabled               = true
    interval_in_minutes   = 10
    workspace_id          = azurerm_log_analytics_workspace.flow_logs[0].workspace_id
    workspace_region      = azurerm_log_analytics_workspace.flow_logs[0].location
    workspace_resource_id = azurerm_log_analytics_workspace.flow_logs[0].id
  }
}

resource "azurerm_log_analytics_workspace" "flow_logs" {
  count = var.enable_flow_logs ? 1 : 0

  name                = "${var.environment}-flow-logs-workspace"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  sku                 = "PerGB2018"
  retention_in_days   = var.flow_logs_retention_days

  tags = local.common_tags
}

# ─── Service Endpoints ────────────────────────
resource "azurerm_subnet" "service_endpoints" {
  count = var.enable_service_endpoints ? 1 : 0

  name                 = "${var.environment}-service-endpoint-subnet"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [cidrsubnet(var.vnet_cidr, 8, 30)]

  service_endpoints = [
    "Microsoft.Storage",
    "Microsoft.Sql",
    "Microsoft.KeyVault",
    "Microsoft.ContainerRegistry",
  ]
}

# ─── Route Table for forced tunneling ─────────
resource "azurerm_route_table" "private" {
  name                = "${var.environment}-private-rt"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name

  route {
    name           = "default"
    address_prefix = "0.0.0.0/0"
    next_hop_type  = "VirtualAppliance"
    next_hop_in_ip_address = var.firewall_private_ip
  }

  tags = local.common_tags
}

resource "azurerm_subnet_route_table_association" "private" {
  subnet_id      = azurerm_subnet.private.id
  route_table_id = azurerm_route_table.private.id
}