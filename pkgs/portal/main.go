package main

import (
	"fmt"
	"net/url"
	"os"
	"strings"

	"github.com/godbus/dbus/v5"
)

const (
	dest  = "org.freedesktop.portal.Desktop"
	obj   = dbus.ObjectPath("/org/freedesktop/portal/desktop")
	iface = "org.freedesktop.portal.Screenshot"
)

// call invokes a portal method and waits for its async Response signal.
// The request path is predictable (sender + token), so we subscribe before
// calling and can't miss a fast reply.
func call(conn *dbus.Conn, method string, opts map[string]dbus.Variant) (map[string]dbus.Variant, error) {
	token := fmt.Sprintf("portal%d", os.Getpid())
	sender := strings.ReplaceAll(strings.TrimPrefix(conn.Names()[0], ":"), ".", "_")
	req := dbus.ObjectPath("/org/freedesktop/portal/desktop/request/" + sender + "/" + token)

	if err := conn.AddMatchSignal(
		dbus.WithMatchObjectPath(req),
		dbus.WithMatchInterface("org.freedesktop.portal.Request"),
		dbus.WithMatchMember("Response"),
	); err != nil {
		return nil, err
	}
	sigs := make(chan *dbus.Signal, 1)
	conn.Signal(sigs)

	opts["handle_token"] = dbus.MakeVariant(token)
	if err := conn.Object(dest, obj).Call(iface+"."+method, 0, "", opts).Err; err != nil {
		return nil, err
	}
	for s := range sigs {
		if s.Path != req || len(s.Body) != 2 {
			continue
		}
		if code := s.Body[0].(uint32); code != 0 {
			return nil, fmt.Errorf("%s: cancelled (%d)", method, code)
		}
		return s.Body[1].(map[string]dbus.Variant), nil
	}
	return nil, fmt.Errorf("%s: bus closed", method)
}

func byte8(v any) uint8 { return uint8(v.(float64)*255 + 0.5) }

func die(err error) { fmt.Fprintln(os.Stderr, err); os.Exit(1) }

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "usage: portal shot|color")
		os.Exit(2)
	}
	conn, err := dbus.ConnectSessionBus()
	if err != nil {
		die(err)
	}
	defer conn.Close()

	switch os.Args[1] {
	case "shot":
		r, err := call(conn, "Screenshot", map[string]dbus.Variant{"interactive": dbus.MakeVariant(true)})
		if err != nil {
			die(err)
		}
		u, err := url.Parse(r["uri"].Value().(string))
		if err != nil {
			die(err)
		}
		fmt.Println(u.Path)
	case "color":
		r, err := call(conn, "PickColor", map[string]dbus.Variant{})
		if err != nil {
			die(err)
		}
		c := r["color"].Value().([]any) // (ddd), each in [0,1]
		fmt.Printf("#%02x%02x%02x\n", byte8(c[0]), byte8(c[1]), byte8(c[2]))
	default:
		os.Exit(2)
	}
}
