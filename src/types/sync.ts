// Sinkron hybrid server lokal → cloud (lihat sissi-billing-service/API.md).

export interface SyncLocalStatus {
  enabled: boolean
  cloud_url: string
  pending: number
  pushed_total: number
  last_push_at: string | null
  last_error: string
  last_error_at: string | null
  online: boolean
}

export interface SyncCloudStatus {
  linked: boolean
  mirror: boolean
  created_at: string | null
  created_by: string
  last_push_at: string | null
  last_ip: string
  pushed_total: number
}

export interface SyncStatus {
  local: SyncLocalStatus
  cloud: SyncCloudStatus
}
