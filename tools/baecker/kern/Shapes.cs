using System;
using System.Collections.Generic;
using System.Numerics;

namespace Baecker;

/// <summary>Alle Grundformen. In Modelldateien ohne Vorsatz benutzbar. Maße in Metern, Y oben, Mitte im Ursprung.</summary>
public static class Shapes
{
	// --- Körper ---

	public static Form Ball(float r) => new Simple(p => p.Length() - r, new Vector3(r));

	/// <summary>Ellipsoid mit den Halbmessern x, y, z.</summary>
	public static Form Egg(float x, float y, float z)
	{
		var i = new Vector3(1 / x, 1 / y, 1 / z); var i2 = i * i;
		float small = MathF.Min(x, MathF.Min(y, z)), big = MathF.Max(x, MathF.Max(y, z));
		return new Simple(p =>
		{
			float k0 = (p * i).Length(), k1 = (p * i2).Length();
			return k1 < 1e-6f ? -small : k0 * (k0 - 1) / k1;
		}, new Vector3(x, y, z), MathF.Min(1 + 0.15f * (big / small - 1), 2));
	}

	/// <summary>Quader mit den vollen Kantenlängen x, y, z und runden Kanten.</summary>
	public static Form Box(float x, float y, float z, float round = 0)
	{
		var h = new Vector3(x, y, z) * 0.5f - new Vector3(round);
		return new Simple(p =>
		{
			var q = Vector3.Abs(p) - h;
			return Vector3.Max(q, Vector3.Zero).Length() + MathF.Min(MathF.Max(q.X, MathF.Max(q.Y, q.Z)), 0) - round;
		}, new Vector3(x, y, z) * 0.5f);
	}

	/// <summary>Zylinder um die Y-Achse, Höhe h, runde Kanten.</summary>
	public static Form Cyl(float r, float h, float round = 0)
	{
		float a = r - round, b = h * 0.5f - round;
		return new Simple(p =>
		{
			float x = MathF.Sqrt(p.X * p.X + p.Z * p.Z) - a, y = MathF.Abs(p.Y) - b;
			return MathF.Min(MathF.Max(x, y), 0) + new Vector2(MathF.Max(x, 0), MathF.Max(y, 0)).Length() - round;
		}, new Vector3(r, h * 0.5f, r));
	}

	/// <summary>Kegelstumpf um die Y-Achse: Radius unten, Radius oben, Höhe.</summary>
	public static Form Cone(float bottom, float top, float h, float round = 0)
	{
		float r1 = MathF.Max(bottom - round, 0), r2 = MathF.Max(top - round, 0), b = h * 0.5f - round;
		var k2 = new Vector2(r2 - r1, 2 * b);
		float i = 1 / k2.LengthSquared();
		return new Simple(p =>
		{
			var q = new Vector2(MathF.Sqrt(p.X * p.X + p.Z * p.Z), p.Y);
			var ca = new Vector2(q.X - MathF.Min(q.X, q.Y < 0 ? r1 : r2), MathF.Abs(q.Y) - b);
			var cb = q - new Vector2(r2, b) + k2 * M.Clamp(Vector2.Dot(new Vector2(r2, b) - q, k2) * i);
			float d = MathF.Sqrt(MathF.Min(ca.LengthSquared(), cb.LengthSquared()));
			return (cb.X < 0 && ca.Y < 0 ? -d : d) - round;
		}, new Vector3(MathF.Max(bottom, top), h * 0.5f, MathF.Max(bottom, top)));
	}

	/// <summary>Kapsel von a (Radius ra) nach b (Radius rb).</summary>
	public static Form Cap(Vector3 a, Vector3 b, float ra, float rb)
	{
		var ba = b - a;
		float l2 = ba.LengthSquared(), rr = ra - rb, a2 = l2 - rr * rr, il2 = 1 / l2;
		var box = new Box3(a, a).Grow(ra).With(new Box3(b, b).Grow(rb));
		return new Custom(p =>
		{
			var pa = p - a;
			float y = Vector3.Dot(pa, ba), z = y - l2, x2 = (pa * l2 - ba * y).LengthSquared(), y2 = y * y * l2, z2 = z * z * l2, k = MathF.Sign(rr) * rr * rr * x2;
			if (MathF.Sign(z) * a2 * z2 > k) return MathF.Sqrt(x2 + z2) * il2 - rb;
			if (MathF.Sign(y) * a2 * y2 < k) return MathF.Sqrt(x2 + y2) * il2 - ra;
			return (MathF.Sqrt(x2 * a2 * il2) + y * rr) * il2 - ra;
		}, box, 1.02f);
	}
	public static Form Cap(Vector3 a, Vector3 b, float r) => Cap(a, b, r, r);

	/// <summary>Ring um die Y-Achse: großer Radius, Dicke.</summary>
	public static Form Ring(float big, float small) => new Simple(p =>
		new Vector2(MathF.Sqrt(p.X * p.X + p.Z * p.Z) - big, p.Y).Length() - small, new Vector3(big + small, small, big + small));

	/// <summary>Schlauch um eine Kurve. radius(t) mit t = 0..1. Mit lobes entstehen Rippen wie aus der Sterntülle:
	/// depth = Tiefe der Täler (Anteil am Radius), twist = Drehung in rad je Meter.</summary>
	public static Form Tube(Curve c, Func<float, float> radius, int lobes = 0, float depth = 0.2f, float twist = 0) => new TubeForm(c, radius, lobes, depth, twist);
	public static Form Tube(Curve c, float radius, int lobes = 0, float depth = 0.2f, float twist = 0) => new TubeForm(c, _ => radius, lobes, depth, twist);

	/// <summary>Zieht einen Umriss die Kurve entlang (x entlang U, y entlang W). twist in rad je Meter, size(t) = Größe.</summary>
	public static Form Sweep(Shape2 s, Curve c, float twist = 0, Func<float, float> size = null) => new SweptForm(c, s, twist, size);

	/// <summary>Drehkörper: Umriss mit x = Abstand zur Achse, y = Höhe.</summary>
	public static Form Lathe(Shape2 s) => new LatheForm(s);
	/// <summary>Drehkörper aus Profilpunkten (Radius, Höhe) von unten nach oben. smooth = weich durch die Punkte;
	/// ein doppelt gesetzter Punkt gibt eine scharfe Ecke.</summary>
	public static Form Lathe(bool smooth, params Vector2[] profile) => new LatheForm(Profile(smooth, profile));

	/// <summary>Umriss in der XZ-Ebene, in Y-Richtung h dick, runde Kanten.</summary>
	public static Form Extrude(Shape2 s, float h, float round = 0) => new ExtrudeForm(s, h, round);

	/// <summary>Regelmäßiges Prisma mit n Seiten um die Y-Achse.</summary>
	public static Form Prism(int n, float r, float h, float bevel = 0)
	{
		var pl = new List<Plane3>();
		for (int i = 0; i < n; i++) pl.Add(new Plane3(new Vector3(MathF.Cos(M.Tau * i / n), 0, MathF.Sin(M.Tau * i / n)), r));
		pl.Add(new Plane3(Vector3.UnitY, h * 0.5f)); pl.Add(new Plane3(-Vector3.UnitY, h * 0.5f));
		return new Facets(pl, bevel);
	}

	/// <summary>Kandiskristall: steht auf y = 0 und zeigt nach oben. Unregelmäßiges Prisma mit schräg geschliffener Spitze.
	/// r = halbe Dicke, h = Höhe, bevel = Breite der gebrochenen Kanten.</summary>
	public static Form Crystal(float r, float h, int seed, int sides = 6, float bevel = 0)
	{
		var rng = new Rng(seed * 31 + 7);
		var pl = new List<Plane3>();
		float start = rng.F(0, M.Tau), flat = rng.F(0.68f, 0.9f);
		for (int i = 0; i < sides; i++)
		{
			float a = start + M.Tau * (i + rng.F(-0.13f, 0.13f)) / sides;
			var n = new Vector3(MathF.Cos(a), rng.F(-0.03f, 0.05f), MathF.Sin(a));
			pl.Add(new Plane3(Vector3.Normalize(n), r * (i % 2 == 0 ? 1 : flat) * rng.F(0.92f, 1.06f)));
		}
		int tips = rng.I(2) + 3;
		var top = new Vector3(rng.F(-0.25f, 0.25f) * r, h, rng.F(-0.25f, 0.25f) * r);
		float ts = rng.F(0, M.Tau);
		for (int i = 0; i < tips; i++)
		{
			float a = ts + M.Tau * (i + rng.F(-0.2f, 0.2f)) / tips, tilt = i == 0 ? rng.F(0.35f, 0.6f) : rng.F(0.75f, 1.15f);
			var n = Vector3.Normalize(new Vector3(MathF.Cos(a) * tilt, 1, MathF.Sin(a) * tilt));
			pl.Add(new Plane3(n, Vector3.Dot(n, top) - rng.F(0, 0.1f) * r));
		}
		pl.Add(new Plane3(-Vector3.UnitY, 0));
		return new Facets(pl, bevel > 0 ? bevel : r * 0.05f);
	}

	/// <summary>Beliebiger geschliffener Körper aus Ebenen (Normale, Abstand vom Ursprung).</summary>
	public static Form Gem(float bevel, params (Vector3 n, float d)[] planes)
	{
		var pl = new List<Plane3>();
		foreach (var (n, d) in planes) pl.Add(new Plane3(Vector3.Normalize(n), d));
		return new Facets(pl, bevel);
	}

	/// <summary>Alles unterhalb von y (im Kasten von ±size um den Ursprung).</summary>
	public static Form Below(float y, float size = 100) => new Custom(p => p.Y - y, new Box3(new Vector3(-size), new Vector3(size, y, size)), 1);
	public static Form Above(float y, float size = 100) => new Custom(p => y - p.Y, new Box3(new Vector3(-size, y, -size), new Vector3(size)), 1);

	/// <summary>Eigene Abstandsfunktion (unter 0 = innen) im Kasten von min bis max.</summary>
	public static Form Fn(Func<Vector3, float> f, Vector3 min, Vector3 max) => new Custom(f, new Box3(min, max));

	/// <summary>Hügelland: alles unterhalb der Höhe h(x, z), im Kasten von min bis max.</summary>
	public static Form Hills(Func<float, float, float> h, Vector3 min, Vector3 max)
	{
		var box = new Box3(min, max);
		var rng = new Rng(11);
		float slope = 0;
		for (int i = 0; i < 2000; i++)
		{
			var p = box.Mid + rng.In(box.Size * 0.5f);
			const float e = 0.05f;
			float d = h(p.X, p.Z);
			slope = MathF.Max(slope, new Vector2(h(p.X + e, p.Z) - d, h(p.X, p.Z + e) - d).Length() / e);
		}
		float s = 1 / MathF.Sqrt(1 + MathF.Min(slope, 6) * MathF.Min(slope, 6) * 0.5f); // steile Hänge: Abstand nicht überschätzen
		return new Custom(p => (p.Y - h(p.X, p.Z)) * s, box, 1.3f);
	}

	// --- Viele ---

	/// <summary>Vereinigt viele Formen; k = weiche Kehle, blend = Farbübergang.</summary>
	public static Form Join(float k, params Form[] all) => new Union(k, 0, all);
	public static Form Join(IEnumerable<Form> all, float k = 0, float blend = 0) => new Union(k, blend, new List<Form>(all).ToArray());
	/// <summary>Vereinigt make(0) … make(n-1).</summary>
	public static Form Each(int n, Func<int, Form> make, float k = 0, float blend = 0)
	{
		var a = new Form[n];
		for (int i = 0; i < n; i++) a[i] = make(i);
		return new Union(k, blend, a);
	}

	// --- Umrisse ---

	public static Shape2 Disk(float r) => new Free(p => p.Length() - r, new Vector2(-r), new Vector2(r));
	public static Shape2 Rect(float w, float h, float round = 0)
	{
		var b = new Vector2(w, h) * 0.5f - new Vector2(round);
		return new Free(p =>
		{
			var q = Vector2.Abs(p) - b;
			return Vector2.Max(q, Vector2.Zero).Length() + MathF.Min(MathF.Max(q.X, q.Y), 0) - round;
		}, new Vector2(-w, -h) * 0.5f, new Vector2(w, h) * 0.5f);
	}
	/// <summary>Vieleck mit scharfen Ecken.</summary>
	public static Shape2 Outline(params Vector2[] p) => new Poly(p);
	/// <summary>Weich geschwungener geschlossener Umriss durch die Punkte.</summary>
	public static Shape2 Blob(params Vector2[] p)
	{
		var v = Array.ConvertAll(p, q => new Vector3(q, 0));
		var s = Curve.Spline(v, true, 8);
		var o = new List<Vector2>();
		for (int i = 0; i < s.Length - 1; i++) o.Add(new Vector2(s[i].X, s[i].Y));
		return new Poly(o);
	}
	/// <summary>Umriss als Radius je Winkel: r(a), a in rad.</summary>
	public static Shape2 Radial(Func<float, float> r, int n = 128)
	{
		var o = new Vector2[n];
		for (int i = 0; i < n; i++) { float a = M.Tau * i / n; o[i] = new Vector2(MathF.Cos(a), MathF.Sin(a)) * r(a); }
		return new Poly(o);
	}
	/// <summary>Stern mit n runden Zacken zwischen r1 (Tal) und r2 (Spitze).</summary>
	public static Shape2 Star(int n, float r1, float r2, float soft = 1) => Radial(a => M.Mix(r1, r2, M.Pow(0.5f + 0.5f * MathF.Cos(a * n), soft)), Math.Max(96, n * 12));
	/// <summary>Herz, Breite rund 2 r, Spitze nach -y.</summary>
	public static Shape2 Heart(float r)
	{
		var o = new Vector2[72];
		for (int i = 0; i < 72; i++)
		{
			float t = M.Tau * i / 72, s = MathF.Sin(t);
			o[i] = new Vector2(16 * s * s * s, 13 * MathF.Cos(t) - 5 * MathF.Cos(2 * t) - 2 * MathF.Cos(3 * t) - MathF.Cos(4 * t)) * (r / 16);
		}
		return new Poly(o);
	}

	/// <summary>Profil für Drehkörper: Punkte (Radius, Höhe) von unten nach oben, an der Achse geschlossen.</summary>
	public static Shape2 Profile(bool smooth, params Vector2[] p)
	{
		var line = new List<Vector2>();
		if (!smooth) line.AddRange(p);
		else
		{
			var part = new List<Vector3>();
			void Flush()
			{
				if (part.Count == 0) return;
				if (part.Count < 3) foreach (var q in part) line.Add(new Vector2(q.X, q.Y));
				else foreach (var q in Curve.Spline(part.ToArray(), false, 8)) line.Add(new Vector2(MathF.Max(q.X, 0), q.Y));
				part.Clear();
			}
			for (int i = 0; i < p.Length; i++)
			{
				part.Add(new Vector3(p[i], 0));
				if (i + 1 < p.Length && p[i + 1] == p[i]) Flush(); // doppelter Punkt = Ecke
			}
			Flush();
		}
		var all = new List<Vector2>(line);
		for (int i = line.Count - 1; i >= 0; i--) all.Add(new Vector2(-line[i].X, line[i].Y));
		for (int i = all.Count - 1; i >= 0; i--) // doppelte Punkte entfernen
			if (Vector2.DistanceSquared(all[i], all[(i + 1) % all.Count]) < 1e-12f && all.Count > 3) all.RemoveAt(i);
		return new Poly(all);
	}
}

/// <summary>Grundform um den Ursprung mit Halbmaßen.</summary>
sealed class Simple : Form
{
	readonly Func<Vector3, float> _f;
	public Simple(Func<Vector3, float> f, Vector3 half, float lip = 1) { _f = f; Box = new Box3(-half, half); Lip = lip; }
	public override float D(Vector3 p) => _f(p);
}

public readonly record struct Plane3(Vector3 N, float D);

/// <summary>Durchschnitt von Halbräumen: Kristalle, Edelsteine, Prismen.</summary>
sealed class Facets : Form
{
	readonly Plane3[] _p; readonly float _k;
	public Facets(List<Plane3> p, float bevel)
	{
		_p = p.ToArray(); _k = bevel; Lip = 1.3f;
		// Kasten: Ecken aus je drei Ebenen
		Box = Box3.Nothing;
		for (int i = 0; i < _p.Length; i++)
			for (int j = i + 1; j < _p.Length; j++)
				for (int l = j + 1; l < _p.Length; l++)
				{
					var c = Vector3.Cross(_p[j].N, _p[l].N);
					float det = Vector3.Dot(_p[i].N, c);
					if (MathF.Abs(det) < 1e-4f) continue;
					var v = (c * _p[i].D + Vector3.Cross(_p[l].N, _p[i].N) * _p[j].D + Vector3.Cross(_p[i].N, _p[j].N) * _p[l].D) / det;
					bool inside = true;
					foreach (var q in _p) if (Vector3.Dot(q.N, v) > q.D + 1e-3f * (1 + MathF.Abs(q.D))) { inside = false; break; }
					if (inside) Box = Box.With(v);
				}
	}
	Facets(Plane3[] p, Facets o) { _p = p; _k = o._k; Box = o.Box; Lip = o.Lip; }
	public override float D(Vector3 p)
	{
		float d = -1e9f;
		foreach (var q in _p) d = _k > 0 ? Chamfer(d, Vector3.Dot(q.N, p) - q.D) : MathF.Max(d, Vector3.Dot(q.N, p) - q.D);
		return d;
	}
	float Chamfer(float a, float b) => MathF.Max(MathF.Max(a, b), (a + b) * 0.70710678f + _k * 0.5f); // gebrochene Kante: eine schmale Fläche
	public override Form Near(Vector3 c, float r)
	{
		float top = D(c) - r * 1.05f;
		int n = 0;
		foreach (var q in _p) if (Vector3.Dot(q.N, c) - q.D + r + _k * 2 + r * 0.45f >= top - r) n++;
		if (n == _p.Length || n == 0) return this;
		var keep = new List<Plane3>();
		foreach (var q in _p) if (Vector3.Dot(q.N, c) - q.D + r + _k * 2 + r * 0.45f >= top - r) keep.Add(q);
		return new Facets(keep.ToArray(), this);
	}
}
