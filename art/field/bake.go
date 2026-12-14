// Offline ray tracer for the Dryline hard-surface overlays. No external packages.
// Input and output have the same packed topology. Only the vertex light bytes change.
package main

import (
	"encoding/binary"
	"fmt"
	"image"
	"image/color"
	"image/png"
	"math"
	"os"
	"runtime"
	"sort"
	"strconv"
	"sync"
)

type v [3]float64

func (a v) add(b v) v       { return v{a[0] + b[0], a[1] + b[1], a[2] + b[2]} }
func (a v) sub(b v) v       { return v{a[0] - b[0], a[1] - b[1], a[2] - b[2]} }
func (a v) mul(s float64) v { return v{a[0] * s, a[1] * s, a[2] * s} }
func (a v) dot(b v) float64 { return a[0]*b[0] + a[1]*b[1] + a[2]*b[2] }
func (a v) cross(b v) v {
	return v{a[1]*b[2] - a[2]*b[1], a[2]*b[0] - a[0]*b[2], a[0]*b[1] - a[1]*b[0]}
}
func (a v) unit() v {
	if a.dot(a) < 1e-22 {
		return v{0, 1, 0}
	}
	return a.mul(1 / math.Sqrt(a.dot(a)))
}
func (a v) inv() v {
	for j := range a {
		if math.Abs(a[j]) < 1e-12 {
			a[j] = 1e-12
		}
		a[j] = 1 / a[j]
	}
	return a
}

type tri struct {
	a, b, c  v
	idx      [3]int
	mat      int
	centroid v
}
type box struct {
	lo, hi v
	l, r   *box
	faces  []tri
}

func tree(tris []tri) *box {
	n := &box{lo: v{100, 100, 100}, hi: v{-100, -100, -100}}
	for _, f := range tris {
		for _, p := range [3]v{f.a, f.a.add(f.b), f.a.add(f.c)} {
			for j := range p {
				n.lo[j] = min(n.lo[j], p[j])
				n.hi[j] = max(n.hi[j], p[j])
			}
		}
	}
	if len(tris) <= 6 {
		n.faces = tris
		return n
	}
	axis := 0
	for j := 1; j < 3; j++ {
		if n.hi[j]-n.lo[j] > n.hi[axis]-n.lo[axis] {
			axis = j
		}
	}
	sort.Slice(tris, func(i, j int) bool { return tris[i].centroid[axis] < tris[j].centroid[axis] })
	mid := len(tris) / 2
	n.l = tree(tris[:mid])
	n.r = tree(tris[mid:])
	return n
}

type ray struct {
	o, d, iv v
	t, u, w  float64
	hit      *tri
}

func (n *box) trace(r *ray) {
	a, b := 0., r.t
	for j := 0; j < 3; j++ {
		t0, t1 := (n.lo[j]-r.o[j])*r.iv[j], (n.hi[j]-r.o[j])*r.iv[j]
		if t0 > t1 {
			t0, t1 = t1, t0
		}
		a = max(a, t0)
		b = min(b, t1)
		if a > b {
			return
		}
	}
	if n.l != nil {
		n.l.trace(r)
		n.r.trace(r)
		return
	}
	for j := range n.faces {
		f := &n.faces[j]
		p := r.d.cross(f.c)
		det := f.b.dot(p)
		if math.Abs(det) < 1e-13 {
			continue
		}
		q := r.o.sub(f.a)
		u := q.dot(p) / det
		if u < 0 || u > 1 {
			continue
		}
		z := q.cross(f.b)
		w := r.d.dot(z) / det
		if w < 0 || u+w > 1 {
			continue
		}
		t := f.c.dot(z) / det
		if t > .00028 && t < r.t {
			r.t, r.hit, r.u, r.w = t, f, u, w
		}
	}
}
func parallel(n int, fn func(int)) {
	workers := runtime.GOMAXPROCS(0)
	var wg sync.WaitGroup
	for i := 0; i < workers; i++ {
		wg.Add(1)
		go func(start int) {
			defer wg.Done()
			for k := start; k < n; k += workers {
				fn(k)
			}
		}(i)
	}
	wg.Wait()
}
func check(err error) {
	if err != nil {
		panic(err)
	}
}
func main() {
	if len(os.Args) != 4 {
		panic("input.bin outputStem samples")
	}
	raw, e := os.ReadFile(os.Args[1])
	check(e)
	out := os.Args[2]
	samples, e := strconv.Atoi(os.Args[3])
	check(e)
	if samples < 16 || samples > 2048 {
		panic("sample budget")
	}
	word := func(i int) int { return int(binary.LittleEndian.Uint16(raw[i:])) }
	nv, nt, nc := word(0), word(2), int(raw[4])
	first := 5 + nc*3
	if len(raw) != first+7*(nv+nt) || nt < 1 || nt > 19000 {
		panic("asset header")
	}
	pos, norm := make([]v, nv), make([]v, nv)
	faces := make([]tri, nt)
	for i := range pos {
		for j := range pos[i] {
			pos[i][j] = float64(int16(word(first+7*i+j*2))) / 8192
		}
	}
	for i := range faces {
		at := first + 7*(i+nv)
		ids := [3]int{word(at), word(at + 2), word(at + 4)}
		a, b, c := pos[ids[0]], pos[ids[1]], pos[ids[2]]
		faces[i] = tri{a, b.sub(a), c.sub(a), ids, int(raw[at+6]), a.add(b).add(c).mul(1. / 3)}
		normal := b.sub(a).cross(c.sub(a)).unit()
		for _, k := range ids {
			norm[k] = norm[k].add(normal)
		}
	}
	scene := tree(faces)
	// Deterministic, cosine-weighted hemisphere sampling. A per-vertex rotation
	// avoids repeating the same sample direction on every triangle in a strip.
	parallel(nv, func(i int) {
		n := norm[i].unit()
		norm[i] = n
		ref := v{0, 1, 0}
		if math.Abs(n[1]) > .93 {
			ref = v{0, 0, 1}
		}
		tangent := ref.cross(n).unit()
		bit := n.cross(tangent)
		orig := pos[i].add(n.mul(.00056))
		sum := 0.
		phase := float64((i*2654435761)&65535) * 2 * math.Pi / 65536
		for s := 0; s < samples; s++ {
			p := (float64(s) + .5) / float64(samples)
			sn, cs := math.Sincos(phase + float64(s)*2.399963229728653)
			d := tangent.mul(cs * math.Sqrt(p)).add(bit.mul(sn * math.Sqrt(p))).add(n.mul(math.Sqrt(1 - p)))
			r := ray{o: orig, d: d, iv: d.inv(), t: .093}
			scene.trace(&r)
			if r.hit != nil {
				sum += 1 - r.t/.093
			}
		}
		at := first + 7*i + 6
		worn := float64(raw[at])
		lit := (.73*worn + 4.05) * (1 - .49*sum/float64(samples))
		raw[at] = byte(math.Round(max(4., min(15., lit))))
	})
	check(os.WriteFile(out+".bin", raw, 0600))
	// Off-engine model review plate. These overlays do not include camera-only
	// hands, dials or lights, which are composited in Roblox Studio.
	const width, height = 1280, 640
	plate := image.NewRGBA(image.Rect(0, 0, width, height))
	view := v{1, -.27, -.44}.unit()
	right := view.cross(v{0, 1, 0}).unit()
	up := right.cross(view).unit()
	center := scene.lo.add(scene.hi).mul(.5)
	extent := v{}
	for _, x := range pos {
		delta := x.sub(center)
		extent[0] = max(extent[0], math.Abs(delta.dot(right)))
		extent[1] = max(extent[1], math.Abs(delta.dot(up)))
	}
	scale := max(2.36*extent[0]/width, 2.36*extent[1]/height)
	key := v{-.56, 1, .27}.unit()
	rim := v{.68, .55, -.94}.unit()
	parallel(height, func(y int) {
		for x := 0; x < width; x++ {
			sum := v{}
			for sy := 0; sy < 2; sy++ {
				for sx := 0; sx < 2; sx++ {
					dx, dy := float64(x-width/2)+.25+.5*float64(sx), float64(height/2-y)-.25-.5*float64(sy)
					o := center.add(right.mul(dx * scale)).add(up.mul(dy * scale)).sub(view.mul(4))
					r := ray{o: o, d: view, iv: view.inv(), t: 8}
					scene.trace(&r)
					if r.hit == nil {
						bg := math.Exp(-dx*dx/350000 - dy*dy/87000)
						sum = sum.add(v{15 + 24*bg, 20 + 30*bg, 23 + 32*bg})
						continue
					}
					f := r.hit
					n := v{}
					ao := 0.
					for j, w := range [3]float64{1 - r.u - r.w, r.u, r.w} {
						id := f.idx[j]
						n = n.add(norm[id].mul(w))
						ao += float64(raw[first+7*id+6]) * w / 15
					}
					n = n.unit()
					if n.dot(view) > 0 {
						n = n.mul(-1)
					}
					loc := o.add(view.mul(r.t)).add(n.mul(.0009))
					shadow := ray{o: loc, d: key, iv: key.inv(), t: 2}
					scene.trace(&shadow)
					vis := 1.
					if shadow.hit != nil {
						vis = .25
					}
					diffuse := .5 + .86*max(n.dot(key), 0.)*vis
					spec := math.Pow(max(n.dot(key.sub(view).unit()), 0.), 42) * 143 * vis
					edge := math.Pow(max(n.dot(rim), 0.), 3) * 106
					for j := range sum {
						base := float64(raw[5+3*f.mat+j])
						sum[j] += ao * (base*diffuse + spec + edge*(.71+.14*float64(j)))
					}
				}
			}
			toByte := func(x float64) uint8 { return uint8(min(255., max(0., x*.25))) }
			plate.SetRGBA(x, y, color.RGBA{toByte(sum[0]), toByte(sum[1]), toByte(sum[2]), 255})
		}
	})
	f, e := os.Create(out + ".png")
	check(e)
	check(png.Encode(f, plate))
	check(f.Close())
	fmt.Printf("%s %d vertices %d triangles %d indirect rays\n", out, nv, nt, nv*samples)
}
