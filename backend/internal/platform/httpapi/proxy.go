package httpapi

import (
	"fmt"
	"net"
	"net/http"
	"net/netip"
	"strings"
)

// ProxyIP accepts the single address written by an explicitly trusted edge.
func ProxyIP(config string) (func(http.Handler) http.Handler, error) {
	var trusted []netip.Prefix
	for cidr := range strings.SplitSeq(config, ",") {
		cidr = strings.TrimSpace(cidr)
		if cidr == "" {
			continue
		}
		prefix, err := netip.ParsePrefix(cidr)
		if err != nil {
			return nil, fmt.Errorf("invalid trusted proxy CIDR %q: %w", cidr, err)
		}
		trusted = append(trusted, prefix.Masked())
	}
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			source, _, _ := net.SplitHostPort(r.RemoteAddr)
			peer, err := netip.ParseAddr(source)
			if err == nil {
				for _, prefix := range trusted {
					if !prefix.Contains(peer.Unmap()) {
						continue
					}
					values := r.Header.Values("X-Real-IP")
					if len(values) == 1 {
						if client, err := netip.ParseAddr(values[0]); err == nil && client.Zone() == "" {
							r2 := r.Clone(r.Context())
							r2.RemoteAddr = net.JoinHostPort(client.Unmap().String(), "0")
							next.ServeHTTP(w, r2)
							return
						}
					}
					break
				}
			}
			next.ServeHTTP(w, r)
		})
	}, nil
}
