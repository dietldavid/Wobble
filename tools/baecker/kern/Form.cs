using System;
using System.Collections.Generic;
using System.Numerics;
using System.Runtime.CompilerServices;

namespace Baecker;

public struct Box3
{
	public Vector3 Min, Max;
	public Box3(Vector3 min, Vector3 max) { Min = min; Max = max; }
	public static Box3 Nothing => new(new Vector3(1e9f), new Vector3(-1e9f));
	public readonly Vector3 Size => Max - Min;
	public readonly Vector3 Mid => (Min + Max) * 0.5f;
	public readonly float Longest => MathF.Max(Size.X, MathF.Max(Size.Y, Size.Z));

	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	public readonly float Dist(Vector3 p) => Vector3.Max(Vector3.Max(Min - p, p - Max), Vector3.Zero).Length();
	public readonly Box3 Grow(float r) => new(Min - new Vector3(r), Max + new Vector3(r));
	public readonly Box3 With(Box3 o) => new(Vector3.Min(Min, o.Min), Vector3.Max(Max, o.Max));
	public readonly Box3 With(Vector3 p) => new(Vector3.Min(Min, p), Vector3.Max(Max, p));
	public readonly Box3 Common(Box3 o) => new(Vector3.Max(Min, o.Min), Vector3.Min(Max, o.Max));
	public readonly bool Has(Vector3 p) => p.X >= Min.X && p.Y >= Min.Y && p.Z >= Min.Z && p.X <= Max.X && p.Y <= Max.Y && p.Z <= Max.Z;

	/// <summary>Kasten um das Bild einer Abbildung (an 5×5×5 Stellen geprüft).</summary>
	public readonly Box3 Through(Func<Vector3, Vector3> map)
	{
		var b = Nothing;
		for (int i = 0; i < 125; i++)
			b = b.With(map(Min + Size * new Vector3(i % 5, i / 5 % 5, i / 25) * 0.25f));
		return b;
	}
}

/// <summary>Stelle auf der Oberfläche, wie sie eine Malfunktion bekommt.</summary>
public struct Hit
{
	public Vector3 P; // Ort in den Maßen der bemalten Form (vor deren Move/Turn/Scale)
	public Vector3 N; // Normale dort
	public Vector3 World; // Ort im fertigen Modell
	public Vector3 Up; // Normale im fertigen Modell
	public float Ao; // 1 = frei, 0 = tief in einer Ritze
	public float Curve; // über 0 Kante, unter 0 Rille, etwa -1..1
}

/// <summary>Ein Körper als Abstandsfunktion: D(p) unter 0 heißt innen. Alle Methoden liefern eine neue Form.</summary>
public abstract partial class Form
{
	public Box3 Box; // darin liegt der ganze Körper
	public float Lip = 1; // größte Steigung von D
	public bool Painted; // hat eine eigene Bemalung

	public abstract float D(Vector3 p);

	/// <summary>Abstand und Aussehen. look kommt mit der geerbten Bemalung herein.</summary>
	public virtual float See(in Hit h, ref Look look) => D(h.P);

	/// <summary>Vereinfachte Form, die in der Kugel um c mit Radius r genau dasselbe liefert.</summary>
	public virtual Form Near(Vector3 c, float r) => this;

	public Vector3 Normal(Vector3 p, float e = 1e-3f)
	{
		var a = new Vector3(e, -e, -e); var b = new Vector3(-e, -e, e); var c = new Vector3(-e, e, -e); var d = new Vector3(e, e, e);
		var n = a * D(p + a) + b * D(p + b) + c * D(p + c) + d * D(p + d);
		float l = n.Length();
		return l > 1e-20f ? n / l : Vector3.UnitY;
	}

	// --- Lage ---

	public Form Move(Vector3 by) => Placed.Make(this, Quaternion.Identity, by, 1);
	public Form Move(float x, float y, float z) => Move(new Vector3(x, y, z));
	public Form Up(float y) => Move(0, y, 0);

	/// <summary>Drehen in Grad: erst um X, dann Y, dann Z (jeweils um den Ursprung).</summary>
	public Form Turn(float x, float y, float z) => Placed.Make(this,
		Quaternion.CreateFromAxisAngle(Vector3.UnitZ, M.Rad(z)) * Quaternion.CreateFromAxisAngle(Vector3.UnitY, M.Rad(y)) * Quaternion.CreateFromAxisAngle(Vector3.UnitX, M.Rad(x)), Vector3.Zero, 1);
	public Form Turn(Quaternion q) => Placed.Make(this, q, Vector3.Zero, 1);
	/// <summary>Kippt die Y-Achse auf die Richtung up.</summary>
	public Form Aim(Vector3 up) => Turn(M.Upright(up));
	public Form Scale(float s) => Placed.Make(this, Quaternion.Identity, Vector3.Zero, s);
	/// <summary>Ungleich strecken. Rundungen und Verschmelzungen strecken mit.</summary>
	public Form Stretch(float x, float y, float z) => new Stretched(this, new Vector3(x, y, z));
	/// <summary>Stellt die Form mit ihrer Unterkante auf y = 0.</summary>
	public Form Sit() => Up(-Box.Min.Y);

	// --- Verknüpfen ---

	/// <summary>Dazu, mit weicher Kehle k (Meter). blend = Breite des Farbübergangs, 0 = scharfe Grenze.</summary>
	public Form Add(Form other, float k = 0, float blend = 0) => new Union(k, blend, this, other);
	/// <summary>Wegschneiden. Ist other bemalt, bekommt die Schnittfläche dessen Aussehen.</summary>
	public Form Cut(Form other, float k = 0) => new Carved(this, other, k, false);
	/// <summary>Nur den gemeinsamen Teil behalten.</summary>
	public Form Keep(Form other, float k = 0) => new Carved(this, other, k, true);
	public static Form operator |(Form a, Form b) => a.Add(b);
	public static Form operator -(Form a, Form b) => a.Cut(b);
	public static Form operator &(Form a, Form b) => a.Keep(b);

	// --- Verändern ---

	/// <summary>Überall r dicker (rundet Kanten) oder dünner.</summary>
	public Form Grow(float r) => new Grown(this, r);
	/// <summary>Hohl, mit Wandstärke t nach innen.</summary>
	public Form Hollow(float t) => new Shelled(this, t);
	/// <summary>Oberfläche um f(p) Meter nach außen versetzen, z. B. p => 0.03f * Fbm(p * 4).</summary>
	public Form Bump(Func<Vector3, float> f) => new Bumped(this, f);
	/// <summary>Um die Y-Achse verdrehen, Grad je Meter Höhe.</summary>
	public Form Twist(float degreesPerMeter)
	{
		float k = M.Rad(degreesPerMeter);
		float r = MathF.Max(MathF.Max(MathF.Abs(Box.Min.X), MathF.Abs(Box.Max.X)), MathF.Max(MathF.Abs(Box.Min.Z), MathF.Abs(Box.Max.Z))) * 1.2f;
		return new Warped(this, p =>
		{
			var (s, c) = MathF.SinCos(k * p.Y);
			return new Vector3(c * p.X - s * p.Z, p.Y, s * p.X + c * p.Z);
		}, new Box3(new Vector3(-r, Box.Min.Y, -r), new Vector3(r, Box.Max.Y, r)));
	}

	/// <summary>Biegt eine Form, die entlang Y steht, nach +X. radius = Krümmungsradius in Metern (negativ: nach -X).</summary>
	public Form Bend(float radius)
	{
		float r = radius;
		Vector3 Back(Vector3 p)
		{
			float x = r - p.X, a = MathF.Atan2(p.Y, x * MathF.Sign(r)) * MathF.Sign(r);
			return new Vector3(r - MathF.Sign(r) * MathF.Sqrt(x * x + p.Y * p.Y), a * r * 1f, p.Z);
		}
		Vector3 Forth(Vector3 p)
		{
			float a = p.Y / r, q = r - p.X;
			return new Vector3(r - q * MathF.Cos(a), q * MathF.Sin(a), p.Z);
		}
		return new Warped(this, r > 0 ? Back : p =>
		{
			float x = p.X - r, a = MathF.Atan2(p.Y, x);
			return new Vector3(MathF.Sqrt(x * x + p.Y * p.Y) + r, a * -r, p.Z);
		}, Box.Through(Forth).Grow(Box.Longest * 0.04f));
	}

	/// <summary>Freie Verformung: map bildet einen Ort im Ergebnis auf den Ort in dieser Form ab. grow = wie viel weiter der Kasten wird.</summary>
	public Form Warp(Func<Vector3, Vector3> map, float grow = 0.1f) => new Warped(this, map, Box.Grow(grow));

	/// <summary>Spiegelt die Seite mit positivem X auf die andere.</summary>
	public Form MirrorX(float k = 0) => new Mirrored(this, 0, k);
	public Form MirrorY(float k = 0) => new Mirrored(this, 1, k);
	public Form MirrorZ(float k = 0) => new Mirrored(this, 2, k);
	/// <summary>n gleiche Kopien im Kreis um die Y-Achse. Die Vorlage liegt auf der +X-Seite.</summary>
	public Form Around(int n, float k = 0) => new Circled(this, n, k);
	/// <summary>n Kopien in einer Reihe, mittig um den Ursprung.</summary>
	public Form Row(int n, Vector3 step, float k = 0) => new Rowed(this, n, step, k);

	// --- Bemalen (später Gemaltes überdeckt früher Gemaltes) ---

	public Form Paint(Look look) => new Coated(this, look, null);
	/// <summary>Farbe je Stelle: h = Ort und Normale, old = was darunter gemalt ist.</summary>
	public Form Paint(Func<Hit, Look, Look> f) => new Coated(this, default, f);
	public Form Paint(Func<Hit, Look> f) => new Coated(this, default, (h, _) => f(h));
	/// <summary>Färbt alles, was in der Form mask liegt. soft = Breite des Übergangs, 0 = scharf.</summary>
	public Form Dye(Form mask, Look look, float soft = 0) => new Dyed(this, mask, look, soft);

	// --- Abtasten ---

	/// <summary>Erster Treffer eines Strahls von außen, oder null.</summary>
	public Hit? Ray(Vector3 from, Vector3 dir, float max = 1000)
	{
		dir = M.Unit(dir);
		float t = 0, step = 1 / MathF.Max(Lip, 1);
		for (int i = 0; i < 400 && t < max; i++)
		{
			var p = from + dir * t;
			float d = D(p);
			if (d < 1e-4f * MathF.Max(1, Box.Longest * 0.1f))
			{
				var n = Normal(p, Box.Longest * 0.0005f + 1e-4f);
				return new Hit { P = p, N = n, World = p, Up = n, Ao = 1 };
			}
			t += MathF.Max(d * step, 1e-4f);
		}
		return null;
	}

	/// <summary>Verteilt bis zu n kleine Formen gleichmäßig auf der Oberfläche, Abstand mindestens dist. make bekommt die
	/// Stelle und Zufall und liefert die Form (Y = von der Oberfläche weg) oder null. Ergebnis: nur das Gestreute.</summary>
	public Form Strew(int n, float dist, int seed, Func<Hit, Rng, Form> make, float k = 0)
	{
		var rng = new Rng(seed);
		var list = new List<Form>();
		var spots = new List<Vector3>();
		var mid = Box.Mid;
		float r = Box.Size.Length() * 0.5f + 0.01f;
		for (int i = 0; i < n * 40 && list.Count < n; i++)
		{
			var dir = rng.Dir();
			M.Across(dir, out var a, out var b);
			float ang = rng.F(0, M.Tau), rad = MathF.Sqrt(rng.F()) * r;
			var hit = Ray(mid - dir * r + a * MathF.Cos(ang) * rad + b * MathF.Sin(ang) * rad, dir, r * 2);
			if (hit == null) continue;
			bool free = true;
			foreach (var s in spots)
				if (Vector3.DistanceSquared(s, hit.Value.P) < dist * dist) { free = false; break; }
			if (!free) continue;
			var f = make(hit.Value, rng);
			if (f == null) continue;
			spots.Add(hit.Value.P);
			list.Add(f.Turn(Quaternion.CreateFromAxisAngle(Vector3.UnitY, rng.F(0, M.Tau))).Aim(hit.Value.N).Move(hit.Value.P));
		}
		return list.Count == 0 ? new Nothing() : new Union(k, 0, list.ToArray());
	}

	/// <summary>Größte Steigung einer Funktion, an Stichproben im Kasten geschätzt.</summary>
	protected static float Steep(Func<Vector3, float> f, Box3 box, int samples = 400)
	{
		var rng = new Rng(5);
		float best = 0, e = MathF.Max(box.Longest * 0.002f, 1e-4f);
		for (int i = 0; i < samples; i++)
		{
			var p = box.Mid + rng.In(box.Size * 0.5f);
			float d = f(p);
			var g = new Vector3(f(p + new Vector3(e, 0, 0)) - d, f(p + new Vector3(0, e, 0)) - d, f(p + new Vector3(0, 0, e)) - d) / e;
			float l = g.Length();
			if (l > best && l < 50) best = l;
		}
		return best;
	}
}

/// <summary>Leer.</summary>
public sealed class Nothing : Form
{
	public Nothing() { Box = new Box3(Vector3.Zero, Vector3.Zero); }
	public override float D(Vector3 p) => 1e6f;
}

/// <summary>Eigene Abstandsfunktion.</summary>
public sealed class Custom : Form
{
	readonly Func<Vector3, float> _f;
	public Custom(Func<Vector3, float> f, Box3 box, float lip = 0) { _f = f; Box = box; Lip = lip > 0 ? lip : MathF.Max(1, Steep(f, box) * 1.15f); }
	public override float D(Vector3 p) => _f(p);
}

sealed class Placed : Form
{
	readonly Form _f; readonly Quaternion _q; readonly Vector3 _x, _y, _z, _at; readonly float _s, _i; readonly bool _plain;

	public static Form Make(Form f, Quaternion q, Vector3 at, float s)
	{
		if (f is Placed o) // zusammenfassen: erst o, dann neu
			return new Placed(o._f, Quaternion.Normalize(q * o._q), Vector3.Transform(o._at, q) * s + at, o._s * s);
		return new Placed(f, q, at, s);
	}

	Placed(Form f, Quaternion q, Vector3 at, float s)
	{
		_f = f; _q = q; _at = at; _s = s; _i = 1 / s;
		_plain = MathF.Abs(q.W) > 0.9999999f;
		_x = Vector3.Transform(Vector3.UnitX, q); _y = Vector3.Transform(Vector3.UnitY, q); _z = Vector3.Transform(Vector3.UnitZ, q);
		Lip = f.Lip; Painted = f.Painted;
		var b = f.Box;
		var half = b.Size * 0.5f * s;
		var mid = (_x * b.Mid.X + _y * b.Mid.Y + _z * b.Mid.Z) * s + at;
		var ext = Vector3.Abs(_x) * half.X + Vector3.Abs(_y) * half.Y + Vector3.Abs(_z) * half.Z;
		Box = new Box3(mid - ext, mid + ext);
	}

	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	Vector3 Local(Vector3 p)
	{
		p -= _at;
		if (!_plain) p = new Vector3(Vector3.Dot(p, _x), Vector3.Dot(p, _y), Vector3.Dot(p, _z));
		return p * _i;
	}

	public override float D(Vector3 p) => _f.D(Local(p)) * _s;
	public override float See(in Hit h, ref Look look)
	{
		var l = h;
		l.P = Local(h.P);
		if (!_plain) l.N = new Vector3(Vector3.Dot(h.N, _x), Vector3.Dot(h.N, _y), Vector3.Dot(h.N, _z));
		return _f.See(l, ref look) * _s;
	}
	public override Form Near(Vector3 c, float r)
	{
		var f = _f.Near(Local(c), r * _i);
		return ReferenceEquals(f, _f) ? this : new Placed(f, _q, _at, _s);
	}
}

sealed class Stretched : Form
{
	readonly Form _f; readonly Vector3 _i; readonly float _s;
	public Stretched(Form f, Vector3 s)
	{
		_f = f; _i = Vector3.One / s; _s = MathF.Min(MathF.Abs(s.X), MathF.Min(MathF.Abs(s.Y), MathF.Abs(s.Z)));
		Box = new Box3(f.Box.Min * s, f.Box.Max * s); Lip = f.Lip; Painted = f.Painted;
	}
	public override float D(Vector3 p) => _f.D(p * _i) * _s;
	public override float See(in Hit h, ref Look look)
	{
		var l = h; l.P = h.P * _i; l.N = M.Unit(h.N / _i);
		return _f.See(l, ref look) * _s;
	}
	public override Form Near(Vector3 c, float r)
	{
		var f = _f.Near(c * _i, r / _s);
		return ReferenceEquals(f, _f) ? this : new Stretched(f, Vector3.One / _i);
	}
}

/// <summary>Vereinigung beliebig vieler Formen, weich mit Kehle k.</summary>
public sealed class Union : Form
{
	readonly Form[] _a; readonly float _k, _blend;
	public Union(float k, float blend, params Form[] a)
	{
		_a = Array.FindAll(a, f => f is not (null or Nothing));
		if (_a.Length == 0) _a = new Form[] { new Nothing() };
		_k = k; _blend = blend;
		Box = Box3.Nothing; Lip = 0;
		foreach (var f in _a) { Box = Box.With(f.Box); Lip = MathF.Max(Lip, f.Lip); Painted |= f.Painted; }
		if (k > 0) Box = Box.Grow(k * 0.25f);
	}

	public override float D(Vector3 p)
	{
		var a = _a;
		float d = a[0].D(p), k = _k;
		for (int i = 1; i < a.Length; i++)
		{
			var f = a[i];
			if (f.Box.Dist(p) >= d + k) continue;
			d = M.SMin(d, f.D(p), k);
		}
		return d;
	}

	public override float See(in Hit h, ref Look look)
	{
		var from = look;
		float d = _a[0].See(h, ref look), reach = MathF.Max(_k, _blend);
		for (int i = 1; i < _a.Length; i++)
		{
			var f = _a[i];
			if (f.Box.Dist(h.P) >= d + reach) continue;
			var l = from;
			float e = f.See(h, ref l);
			if (_blend > 0) look = look.Mix(l, M.Smooth(-_blend * 0.5f, _blend * 0.5f, d - e));
			else if (e < d) look = l;
			d = M.SMin(d, e, _k);
		}
		return d;
	}

	public override Form Near(Vector3 c, float r)
	{
		Span<float> v = _a.Length <= 512 ? stackalloc float[_a.Length] : new float[_a.Length];
		float top = 1e9f;
		for (int i = 0; i < _a.Length; i++)
		{
			float far = _a[i].Box.Dist(c);
			v[i] = far > top + r + _k ? far : _a[i].D(c) ;
			top = MathF.Min(top, v[i] + _a[i].Lip * r);
		}
		int n = 0;
		bool same = true;
		var keep = new Form[_a.Length];
		float reach = MathF.Max(_k, _blend);
		for (int i = 0; i < _a.Length; i++)
		{
			if (v[i] - _a[i].Lip * r > top + reach) { same = false; continue; }
			var f = _a[i].Near(c, r);
			same &= ReferenceEquals(f, _a[i]);
			keep[n++] = f;
		}
		if (same) return this;
		if (n == 1) return keep[0];
		Array.Resize(ref keep, n);
		return new Union(_k, _blend, keep);
	}
}

/// <summary>a ohne b, oder der gemeinsame Teil.</summary>
sealed class Carved : Form
{
	readonly Form _a, _b; readonly float _k; readonly bool _both;
	public Carved(Form a, Form b, float k, bool both)
	{
		_a = a; _b = b; _k = k; _both = both;
		Lip = MathF.Max(a.Lip, b.Lip); Painted = a.Painted;
		Box = both ? a.Box.Common(b.Box) : a.Box;
	}
	public override float D(Vector3 p)
	{
		float d = _a.D(p);
		if (!_both && _b.Box.Dist(p) > -d + _k) return d; // b ist zu weit weg, um etwas zu ändern
		float e = _b.D(p);
		return M.SMax(d, _both ? e : -e, _k);
	}
	public override float See(in Hit h, ref Look look)
	{
		var from = look;
		float d = _a.See(h, ref look);
		if (!_both && _b.Box.Dist(h.P) > -d + _k) return d;
		float e;
		if (_b.Painted)
		{
			var l = from;
			e = _b.See(h, ref l);
			if (!_both) e = -e;
			if (e > d) look = l;
		}
		else { e = _b.D(h.P); if (!_both) e = -e; }
		return M.SMax(d, e, _k);
	}
	public override Form Near(Vector3 c, float r)
	{
		float d = _a.D(c), e = _b.D(c);
		if (!_both) e = -e;
		if (e + _b.Lip * r + _k < d - _a.Lip * r) return _a.Near(c, r);
		if (!_b.Painted && !_a.Painted && d + _a.Lip * r + _k < e - _b.Lip * r && _both) return _b.Near(c, r);
		var a = _a.Near(c, r); var b = _b.Near(c, r);
		return ReferenceEquals(a, _a) && ReferenceEquals(b, _b) ? this : new Carved(a, b, _k, _both);
	}
}

sealed class Grown : Form
{
	readonly Form _f; readonly float _r;
	public Grown(Form f, float r) { _f = f; _r = r; Box = f.Box.Grow(r); Lip = f.Lip; Painted = f.Painted; }
	public override float D(Vector3 p) => _f.D(p) - _r;
	public override float See(in Hit h, ref Look look) => _f.See(h, ref look) - _r;
	public override Form Near(Vector3 c, float r) { var f = _f.Near(c, r); return ReferenceEquals(f, _f) ? this : new Grown(f, _r); }
}

sealed class Shelled : Form
{
	readonly Form _f; readonly float _t;
	public Shelled(Form f, float t) { _f = f; _t = t * 0.5f; Box = f.Box; Lip = f.Lip; Painted = f.Painted; }
	public override float D(Vector3 p) => MathF.Abs(_f.D(p) + _t) - _t;
	public override float See(in Hit h, ref Look look) => MathF.Abs(_f.See(h, ref look) + _t) - _t;
	public override Form Near(Vector3 c, float r) { var f = _f.Near(c, r); return ReferenceEquals(f, _f) ? this : new Shelled(f, _t * 2); }
}

sealed class Bumped : Form
{
	readonly Form _f; readonly Func<Vector3, float> _h; readonly float _most;
	public Bumped(Form f, Func<Vector3, float> h)
	{
		_f = f; _h = h; Painted = f.Painted;
		var rng = new Rng(9);
		float most = 0;
		for (int i = 0; i < 400; i++) most = MathF.Max(most, MathF.Abs(h(f.Box.Mid + rng.In(f.Box.Size * 0.5f))));
		_most = most * 1.25f + 1e-6f;
		Box = f.Box.Grow(_most); Lip = f.Lip + Steep(h, f.Box) * 1.1f;
	}
	Bumped(Form f, Bumped o) { _f = f; _h = o._h; _most = o._most; Box = o.Box; Lip = o.Lip; Painted = o.Painted; }
	public override float D(Vector3 p)
	{
		float d = _f.D(p);
		return d > _most * 4 ? d - _most : d < -_most * 4 ? d + _most : d - _h(p); // weit weg zählt das Relief nicht
	}
	public override float See(in Hit h, ref Look look) { float d = _f.See(h, ref look); return MathF.Abs(d) > _most * 4 ? d : d - _h(h.P); }
	public override Form Near(Vector3 c, float r)
	{
		var f = _f.Near(c, r);
		return ReferenceEquals(f, _f) ? this : new Bumped(f, this);
	}
}

sealed class Warped : Form
{
	readonly Form _f; readonly Func<Vector3, Vector3> _map; readonly float _stretch;
	public Warped(Form f, Func<Vector3, Vector3> map, Box3 box)
	{
		_f = f; _map = map; Box = box; Painted = f.Painted;
		var rng = new Rng(3);
		float most = 1, e = MathF.Max(box.Longest * 0.002f, 1e-4f);
		for (int i = 0; i < 300; i++) // größte Dehnung der Abbildung
		{
			var p = box.Mid + rng.In(box.Size * 0.5f);
			var dir = rng.Dir();
			float s = Vector3.Distance(map(p + dir * e), map(p)) / e;
			if (s < 20) most = MathF.Max(most, s);
		}
		_stretch = most * 1.1f; Lip = f.Lip * _stretch;
	}
	Warped(Form f, Warped o) { _f = f; _map = o._map; _stretch = o._stretch; Box = o.Box; Lip = o.Lip; Painted = o.Painted; }
	public override float D(Vector3 p) => _f.D(_map(p));
	public override float See(in Hit h, ref Look look)
	{
		var l = h; l.P = _map(h.P);
		const float e = 1e-3f; // Normale mitdrehen
		var j = new Vector3(Vector3.Dot(h.N, Vector3.UnitX), Vector3.Dot(h.N, Vector3.UnitY), Vector3.Dot(h.N, Vector3.UnitZ));
		l.N = M.Unit(_map(h.P + j * e) - l.P);
		return _f.See(l, ref look);
	}
	public override Form Near(Vector3 c, float r)
	{
		var f = _f.Near(_map(c), r * _stretch);
		return ReferenceEquals(f, _f) ? this : new Warped(f, this);
	}
}

sealed class Mirrored : Form
{
	readonly Form _f; readonly int _axis; readonly float _k;
	public Mirrored(Form f, int axis, float k)
	{
		_f = f; _axis = axis; _k = k; Lip = f.Lip; Painted = f.Painted;
		var flip = axis == 0 ? new Vector3(-1, 1, 1) : axis == 1 ? new Vector3(1, -1, 1) : new Vector3(1, 1, -1);
		var a = f.Box.Min * flip; var b = f.Box.Max * flip;
		Box = f.Box.With(new Box3(Vector3.Min(a, b), Vector3.Max(a, b)));
	}
	Vector3 Fold(Vector3 p)
	{
		float x = _axis == 0 ? p.X : _axis == 1 ? p.Y : p.Z;
		x = _k > 0 ? MathF.Sqrt(x * x + _k * _k * 0.25f) : MathF.Abs(x);
		if (_axis == 0) p.X = x; else if (_axis == 1) p.Y = x; else p.Z = x;
		return p;
	}
	public override float D(Vector3 p) => _f.D(Fold(p));
	public override float See(in Hit h, ref Look look)
	{
		var l = h; l.P = Fold(h.P);
		if (_axis == 0 && h.P.X < 0) l.N.X = -l.N.X; else if (_axis == 1 && h.P.Y < 0) l.N.Y = -l.N.Y; else if (_axis == 2 && h.P.Z < 0) l.N.Z = -l.N.Z;
		return _f.See(l, ref look);
	}
}

sealed class Circled : Form
{
	readonly Form _f; readonly int _n; readonly float _k, _sector;
	public Circled(Form f, int n, float k)
	{
		_f = f; _n = n; _k = k; _sector = M.Tau / n; Lip = f.Lip; Painted = f.Painted;
		Box = Box3.Nothing;
		for (int i = 0; i < n; i++) Box = Box.With(Placed.Make(f, Quaternion.CreateFromAxisAngle(Vector3.UnitY, -i * _sector), Vector3.Zero, 1).Box);
		if (k > 0) Box = Box.Grow(k * 0.25f);
	}
	Vector3 Into(Vector3 p, float i)
	{
		var (s, c) = MathF.SinCos(-i * _sector);
		return new Vector3(c * p.X - s * p.Z, p.Y, s * p.X + c * p.Z);
	}
	public override float D(Vector3 p)
	{
		float a = MathF.Atan2(p.Z, p.X) / _sector, i = MathF.Round(a);
		float d = _f.D(Into(p, i));
		return _n == 1 ? d : M.SMin(d, _f.D(Into(p, a > i ? i + 1 : i - 1)), _k);
	}
	public override float See(in Hit h, ref Look look)
	{
		var from = look;
		float a = MathF.Atan2(h.P.Z, h.P.X) / _sector, i = MathF.Round(a);
		var l = h; l.P = Into(h.P, i); l.N = Into(h.N, i);
		float d = _f.See(l, ref look);
		if (_n == 1) return d;
		float j = a > i ? i + 1 : i - 1;
		l.P = Into(h.P, j); l.N = Into(h.N, j);
		var other = from;
		float e = _f.See(l, ref other);
		if (e < d) look = other;
		return M.SMin(d, e, _k);
	}
}

sealed class Rowed : Form
{
	readonly Form _f; readonly int _n; readonly Vector3 _step; readonly float _k, _i;
	public Rowed(Form f, int n, Vector3 step, float k)
	{
		_f = f; _n = n; _step = step; _k = k; _i = 1 / step.LengthSquared(); Lip = f.Lip; Painted = f.Painted;
		var half = step * ((n - 1) * 0.5f);
		Box = new Box3(f.Box.Min - half, f.Box.Max - half).With(new Box3(f.Box.Min + half, f.Box.Max + half)).Grow(k * 0.25f);
	}
	public override float D(Vector3 p)
	{
		float a = Vector3.Dot(p, _step) * _i + (_n - 1) * 0.5f, i = M.Clamp(MathF.Round(a), 0, _n - 1), j = M.Clamp(a > i ? i + 1 : i - 1, 0, _n - 1);
		float d = _f.D(p - _step * (i - (_n - 1) * 0.5f));
		return j == i ? d : M.SMin(d, _f.D(p - _step * (j - (_n - 1) * 0.5f)), _k);
	}
	public override float See(in Hit h, ref Look look)
	{
		var from = look;
		float a = Vector3.Dot(h.P, _step) * _i + (_n - 1) * 0.5f, i = M.Clamp(MathF.Round(a), 0, _n - 1), j = M.Clamp(a > i ? i + 1 : i - 1, 0, _n - 1);
		var l = h; l.P = h.P - _step * (i - (_n - 1) * 0.5f);
		float d = _f.See(l, ref look);
		if (j == i) return d;
		l.P = h.P - _step * (j - (_n - 1) * 0.5f);
		var other = from;
		float e = _f.See(l, ref other);
		if (e < d) look = other;
		return M.SMin(d, e, _k);
	}
}

sealed class Coated : Form
{
	readonly Form _f; readonly Look _look; readonly Func<Hit, Look, Look> _fn;
	public Coated(Form f, Look look, Func<Hit, Look, Look> fn) { _f = f; _look = look; _fn = fn; Box = f.Box; Lip = f.Lip; Painted = true; }
	public override float D(Vector3 p) => _f.D(p);
	public override float See(in Hit h, ref Look look)
	{
		if (_fn == null) { look = _look; return _f.D(h.P); }
		float d = _f.See(h, ref look);
		look = _fn(h, look);
		return d;
	}
	public override Form Near(Vector3 c, float r) { var f = _f.Near(c, r); return ReferenceEquals(f, _f) ? this : new Coated(f, _look, _fn); }
}

sealed class Dyed : Form
{
	readonly Form _f, _mask; readonly Look _look; readonly float _soft;
	public Dyed(Form f, Form mask, Look look, float soft) { _f = f; _mask = mask; _look = look; _soft = soft; Box = f.Box; Lip = f.Lip; Painted = true; }
	public override float D(Vector3 p) => _f.D(p);
	public override float See(in Hit h, ref Look look)
	{
		float d = _f.See(h, ref look);
		if (_mask.Box.Dist(h.P) > _soft) return d;
		var l = _look;
		float m = _mask.Painted ? _mask.See(h, ref l) : _mask.D(h.P);
		if (_soft > 0) look = look.Mix(l, M.Smooth(_soft * 0.5f, -_soft * 0.5f, m));
		else if (m < 0) look = l;
		return d;
	}
	public override Form Near(Vector3 c, float r) { var f = _f.Near(c, r); return ReferenceEquals(f, _f) ? this : new Dyed(f, _mask, _look, _soft); }
}
