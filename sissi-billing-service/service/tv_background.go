package service

import (
	"context"
	"encoding/base64"
	"net/http"
	"regexp"
	"slices"
	"strings"

	"sissi-billing/data/request"
	"sissi-billing/data/response"
	"sissi-billing/entity"
	"sissi-billing/helper"
)

// TvBackgroundPresets: gambar bawaan yang dibundel di aplikasi TV
// (sissi-billing-tv/assets/backgrounds/<id>.jpg). Urutan = urutan pilihan
// di kasir. Sumbernya sissi-billing-web/scripts/tv-backgrounds.
var TvBackgroundPresets = []string{"nebula", "retro", "senja", "samudra", "pegunungan", "kota", "karbon", "aurora"}

// MaxTvImageBytes membatasi gambar background upload setelah di-decode. Kasir
// memperkecilnya ke 1920 px JPG sebelum upload; batas ini juga menjaga
// body JSON-nya di bawah client_max_body_size nginx (2 MB).
const MaxTvImageBytes = 1 << 20

var dataURLPrefix = regexp.MustCompile(`^data:image/(png|jpeg|webp);base64,`)

// decodeImageDataURL membaca data URL JPG/PNG/WebP dan memastikan isinya
// memang gambar sejenis (bukan sekadar label di depannya).
func decodeImageDataURL(image string, max int, maxLabel, label string) ([]byte, string, error) {
	m := dataURLPrefix.FindString(image)
	if m == "" {
		return nil, "", helper.NewBadRequest(label + " harus PNG, JPG, atau WebP")
	}
	raw, err := base64.StdEncoding.DecodeString(image[len(m):])
	if err != nil || len(raw) == 0 {
		return nil, "", helper.NewBadRequest(label + " rusak")
	}
	if len(raw) > max {
		return nil, "", helper.NewBadRequest(label + " terlalu besar (maksimal " + maxLabel + ")")
	}
	mime := http.DetectContentType(raw)
	if mime != "image/png" && mime != "image/jpeg" && mime != "image/webp" {
		return nil, "", helper.NewBadRequest(label + " harus PNG, JPG, atau WebP")
	}
	return raw, mime, nil
}

// effectiveTvBackground: pilihan yang benar-benar dipakai TV. "custom" tanpa
// gambar atau id yang tidak dikenal kembali ke animasi bawaan.
func effectiveTvBackground(st entity.Setting) response.DeviceTvBackground {
	out := response.DeviceTvBackground{Dim: st.TvBackgroundDim}
	switch {
	case st.TvBackground == entity.TvBackgroundCustom && st.TvImageUpdatedAt != nil:
		out.Id = entity.TvBackgroundCustom
		out.ImageVersion = st.TvImageUpdatedAt.UnixMilli()
	case slices.Contains(TvBackgroundPresets, st.TvBackground):
		out.Id = st.TvBackground
	}
	return out
}

func (s *catalogService) GetTvBackground(ctx context.Context) (response.TvBackgroundResponse, error) {
	st, err := s.settings.Get(ctx)
	if err != nil {
		return response.TvBackgroundResponse{}, err
	}
	out := response.TvBackgroundResponse{Background: st.TvBackground, Dim: st.TvBackgroundDim, Presets: TvBackgroundPresets}
	img, mime, at, err := s.settings.GetTvImage(ctx)
	if err != nil {
		return response.TvBackgroundResponse{}, err
	}
	if img != nil {
		out.Image = "data:" + mime + ";base64," + base64.StdEncoding.EncodeToString(img)
		out.ImageUpdatedAt = at
	}
	return out, nil
}

// SaveTvBackground menyimpan pilihan background (dan gambar upload baru bila
// dikirim), lalu memperbarui semua TV yang menyala.
func (s *catalogService) SaveTvBackground(ctx context.Context, in request.TvBackgroundRequest) (response.TvBackgroundResponse, error) {
	bg := strings.TrimSpace(in.Background)
	if bg != "" && bg != entity.TvBackgroundCustom && !slices.Contains(TvBackgroundPresets, bg) {
		return response.TvBackgroundResponse{}, helper.NewBadRequest("Background tidak dikenal")
	}
	if in.Image = strings.TrimSpace(in.Image); in.Image != "" {
		raw, mime, err := decodeImageDataURL(in.Image, MaxTvImageBytes, "1 MB", "Gambar background")
		if err != nil {
			return response.TvBackgroundResponse{}, err
		}
		if err := s.settings.SaveTvImage(ctx, raw, mime); err != nil {
			return response.TvBackgroundResponse{}, err
		}
	} else if bg == entity.TvBackgroundCustom {
		_, _, at, err := s.settings.GetTvImage(ctx)
		if err != nil {
			return response.TvBackgroundResponse{}, err
		}
		if at == nil {
			return response.TvBackgroundResponse{}, helper.NewBadRequest("Upload gambar background dulu")
		}
	}
	if err := s.settings.SaveTvBackground(ctx, bg, in.Dim); err != nil {
		return response.TvBackgroundResponse{}, err
	}
	s.realtime.RefreshAllDevices(ctx)
	return s.GetTvBackground(ctx)
}

// DeleteTvImage menghapus gambar upload; TV yang memakainya kembali ke
// animasi bawaan.
func (s *catalogService) DeleteTvImage(ctx context.Context) (response.TvBackgroundResponse, error) {
	st, err := s.settings.Get(ctx)
	if err != nil {
		return response.TvBackgroundResponse{}, err
	}
	if err := s.settings.SaveTvImage(ctx, nil, ""); err != nil {
		return response.TvBackgroundResponse{}, err
	}
	if st.TvBackground == entity.TvBackgroundCustom {
		if err := s.settings.SaveTvBackground(ctx, "", st.TvBackgroundDim); err != nil {
			return response.TvBackgroundResponse{}, err
		}
	}
	s.realtime.RefreshAllDevices(ctx)
	return s.GetTvBackground(ctx)
}

// TvImage: gambar upload mentah untuk TV (GET /device/tv-background).
func (s *catalogService) TvImage(ctx context.Context) ([]byte, string, error) {
	img, mime, _, err := s.settings.GetTvImage(ctx)
	if err != nil {
		return nil, "", err
	}
	if img == nil {
		return nil, "", helper.NewNotFound("Belum ada gambar background")
	}
	return img, mime, nil
}
