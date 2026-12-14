terraform {
  required_version = ">= 1.10.0, < 2.0.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.81.0"
    }
  }
}

variable "subscription_id" {
  description = "ID of the Azure lab subscription."
  type        = string
}

variable "location" {
  description = "Azure region for the Sentinel workspace."
  type        = string
  default     = "eastus2"
}

provider "azurerm" {
  features {}

  subscription_id                 = var.subscription_id
  resource_provider_registrations = "none"
}

resource "azurerm_resource_group" "lab" {
  name     = "rg-p20-sentinel"
  location = var.location
}

resource "azurerm_log_analytics_workspace" "lab" {
  name                = "law-p20-sentinel-${substr(replace(var.subscription_id, "-", ""), 0, 12)}"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
}

resource "azurerm_sentinel_log_analytics_workspace_onboarding" "lab" {
  workspace_id = azurerm_log_analytics_workspace.lab.id
}

output "workspace_name" {
  value = azurerm_log_analytics_workspace.lab.name
}
