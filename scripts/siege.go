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
	if len(os.Args) > 1 && os.Args[1] == "boards" {
		tests, err := os.ReadFile("board.star")
		if err != nil {
			panic(err)
		}
		t := &starlark.Thread{Name: "boards"}
		t.SetMaxExecutionSteps(2000000)
		_, err = starlark.ExecFileOptions(&syntax.FileOptions{}, t, "board.star", policy+"\n"+string(tests), nil)
		if err != nil {
			panic(err)
		}
		return
	}
	if len(os.Args) > 1 && os.Args[1] == "demote" {
		policy = strings.Replace(policy, "rank - 1", "rank - 2", 1)
	} else if len(os.Args) > 1 && os.Args[1] == "empty" {
		policy = strings.Replace(policy, "base + guard > 0 and ", "", 1)
	} else if len(os.Args) > 1 && os.Args[1] == "crowd" {
		policy = strings.Replace(policy, "inside + arriving <= home", "inside < home", 1)
	} else if len(os.Args) > 1 && os.Args[1] != "garrison" {
		policy = strings.Replace(policy, "power > base", "power >= base", 1)
	}
	if len(os.Args) > 1 && os.Args[1] != "garrison" && policy == string(src) {
		panic("mutation failed")
	}
	t := &starlark.Thread{Name: "siege"}
	t.SetMaxExecutionSteps(2000000)
	global, err := starlark.ExecFileOptions(&syntax.FileOptions{}, t, "attack.star", policy, nil)
	if err != nil {
		panic(err)
	}
	if len(os.Args) > 1 && (os.Args[1] == "garrison" || os.Args[1] == "crowd") {
		for home := range 4 {
			for inside := range 5 {
				for arriving := 1; arriving < 6; arriving++ {
					v, err := starlark.Call(t, global["admits"], starlark.Tuple{starlark.MakeInt(home), starlark.MakeInt(inside), starlark.MakeInt(arriving)}, nil)
					if err != nil {
						panic(err)
					}
					fmt.Println(home, inside, arriving, bool(v.Truth()))
				}
			}
		}
		return
	}
	for p := 0; p <= 48; p++ {
		for b := 0; b <= 3; b++ {
			for g := 0; g <= 48; g++ {
				v, err := starlark.Call(t, global["siege"], starlark.Tuple{starlark.MakeInt(p), starlark.MakeInt(b), starlark.MakeInt(g)}, nil)
				if err != nil {
					panic(err)
				}
				rank, err := starlark.Call(t, global["remaining"], starlark.Tuple{starlark.MakeInt(g % 4)}, nil)
				if err != nil {
					panic(err)
				}
				fmt.Println(p, b, g, bool(v.(starlark.Bool)), rank)
			}
		}
	}
}
