// Compare every siege strength to the executable model in a temporary host.
package main

import (
	"fmt"
	"go.starlark.net/starlark"
	"go.starlark.net/syntax"
	"os"
	"strings"
)

func main() {
	src, err := os.ReadFile("packs/conquestor/attack.star")
	if err != nil {
		panic(err)
	}
	policy := string(src)
	if len(os.Args) > 1 {
		policy = strings.Replace(policy, "power > base", "power >= base", 1)
	}
	t := &starlark.Thread{Name: "siege"}
	t.SetMaxExecutionSteps(100000)
	global, err := starlark.ExecFileOptions(&syntax.FileOptions{}, t, "attack.star", policy, nil)
	if err != nil {
		panic(err)
	}
	for p := 0; p <= 18; p++ {
		for b := 1; b <= 3; b++ {
			for g := 0; g <= 3; g++ {
				v, err := starlark.Call(t, global["siege"], starlark.Tuple{starlark.MakeInt(p), starlark.MakeInt(b), starlark.MakeInt(g)}, nil)
				if err != nil {
					panic(err)
				}
				fmt.Println(p, b, g, bool(v.(starlark.Bool)))
			}
		}
	}
}
