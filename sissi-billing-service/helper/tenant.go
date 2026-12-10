package helper

import (
	"context"

	"github.com/google/uuid"
)

type tenantKey struct{}

// WithTenant menempelkan tenant (rental) ke ctx. Diisi middleware dari token
// login atau token TV; repository membaca tenant dari sini untuk menyaring
// dan mengisi tenant_id.
func WithTenant(ctx context.Context, tenantID uuid.UUID) context.Context {
	return context.WithValue(ctx, tenantKey{}, tenantID)
}

// TenantID mengembalikan tenant di ctx. ok=false bila tidak ada (mis. TV yang
// belum dipasangkan).
func TenantID(ctx context.Context) (uuid.UUID, bool) {
	id, ok := ctx.Value(tenantKey{}).(uuid.UUID)
	return id, ok && id != uuid.Nil
}
