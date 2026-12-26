using System;
using System.Globalization;
using System.Numerics;

namespace Baecker;

/// <summary>Stoffe des Materials konfekt.gdshader. Die Nummern stehen auch im Shader.</summary>
public enum Stoff : byte
{
	Guss = 0, Gummi = 1, Zucker = 2, Sahne = 3, Biskuit = 4, Keks = 5, Waffel = 6, Schoko = 7,
	Kandis = 8, Karamell = 9, Metall = 10, Porzellan = 11, Sand = 12, Baiser = 13, Haut = 14, Licht = 15,
}

/// <summary>Aussehen einer Stelle: Farbe (sRGB 0..1), Stoff, einfärbbar oder nicht. Zwei verschiedene
/// Looks bekommen im Netz eine scharfe, glatte Grenze; Verläufe macht man mit Mix, Lit und Col.</summary>
public readonly struct Look
{
	public readonly Vector3 Rgb;
	public readonly float Solid; // 1 = feste Farbe, 0 = im Spiel einfärbbar (tint)
	public readonly Stoff Stoff;
	public readonly int Key; // gleiche Zahl = keine Grenze im Netz

	Look(Vector3 rgb, float solid, Stoff stoff, int key) { Rgb = rgb; Solid = solid; Stoff = stoff; Key = key; }

	public Look(Vector3 rgb, Stoff stoff, float solid = 1) : this(rgb, solid, stoff, 0)
	{
		Key = HashCode(rgb, stoff, solid);
	}

	/// <summary>Farbe als "#RRGGBB".</summary>
	public Look(string hex, Stoff stoff) : this(Hex(hex), stoff) { }

	/// <summary>Einfärbbar: Im Spiel gilt tint × shade.</summary>
	public static Look Tint(Stoff stoff, float shade = 1) => new(new Vector3(shade), 0, stoff, HashCode(Vector3.One, stoff, 0)); // shade darf verlaufen

	static int HashCode(Vector3 c, Stoff s, float solid)
	{
		int r = (int)(c.X * 255 + 0.5f), g = (int)(c.Y * 255 + 0.5f), b = (int)(c.Z * 255 + 0.5f);
		int h = (r << 16 | g << 8 | b) * 31 + (int)s * 7919 + (solid > 0.5f ? 0 : 104729);
		return h == 0 ? 1 : h;
	}

	public static Vector3 Hex(string hex)
	{
		int v = int.Parse(hex.TrimStart('#'), NumberStyles.HexNumber);
		return new Vector3((v >> 16 & 255) / 255f, (v >> 8 & 255) / 255f, (v & 255) / 255f);
	}

	/// <summary>Verlauf zu einem anderen Look. Gleicher Stoff: ganz ohne Grenze. Anderer Stoff: Grenze bei t = 0.5.</summary>
	public Look Mix(Look o, float t)
	{
		t = M.Clamp(t);
		bool same = Stoff == o.Stoff;
		return new Look(M.Mix(Rgb, o.Rgb, t), M.Mix(Solid, o.Solid, t), same || t < 0.5f ? Stoff : o.Stoff, same || t < 0.5f ? Key : o.Key);
	}

	/// <summary>Verlauf zu einer anderen Farbe.</summary>
	public Look Mix(string hex, float t) => new(M.Mix(Rgb, Hex(hex), M.Clamp(t)), Solid, Stoff, Key);

	/// <summary>Heller (k über 1) oder dunkler (k unter 1), ohne Grenze.</summary>
	public Look Lit(float k) => new(Vector3.Clamp(Rgb * k, Vector3.Zero, Vector3.One), Solid, Stoff, Key);

	/// <summary>Andere Farbe, gleiche Fläche (keine Grenze im Netz).</summary>
	public Look Col(Vector3 rgb) => new(rgb, Solid, Stoff, Key);

	/// <summary>Erzwingt eine eigene Fläche mit scharfer Grenze, auch bei gleicher Farbe.</summary>
	public Look Own(int number) => new(Rgb, Solid, Stoff, Key * 31 + number + 1);
}

/// <summary>Farbtafel des Levels. Bitte benutzen, damit alles zusammenpasst.</summary>
public static class Farbe
{
	public static readonly Look
		Sahne = new("#FFF4E0", Stoff.Sahne), SahneRosa = new("#FFC9D6", Stoff.Sahne), SahneMinze = new("#C6F2E2", Stoff.Sahne),
		Vanille = new("#FFD777", Stoff.Sahne),
		Biskuit = new("#F6C876", Stoff.Biskuit), BiskuitDunkel = new("#D98F3F", Stoff.Biskuit), BiskuitSchoko = new("#7A4226", Stoff.Biskuit),
		BiskuitRot = new("#C22638", Stoff.Biskuit),
		Keks = new("#E3A04F", Stoff.Keks), KeksDunkel = new("#B4672A", Stoff.Keks), KeksSchoko = new("#5F3320", Stoff.Keks),
		Waffel = new("#EBA94C", Stoff.Waffel), WaffelDunkel = new("#BC6C27", Stoff.Waffel),
		Schoko = new("#6B3219", Stoff.Schoko), SchokoDunkel = new("#42200F", Stoff.Schoko), SchokoMilch = new("#97572E", Stoff.Schoko),
		SchokoWeiss = new("#FFEFCB", Stoff.Schoko),
		Himbeere = new("#F0386B", Stoff.Gummi), Kirsche = new("#D3122F", Stoff.Gummi), Minze = new("#35C7A6", Stoff.Gummi),
		Mango = new("#FFB03A", Stoff.Gummi), Zitrone = new("#FFE04A", Stoff.Gummi), Flieder = new("#B58CFF", Stoff.Gummi),
		Koralle = new("#FF7D8F", Stoff.Gummi), Tuerkis = new("#2FD0C4", Stoff.Gummi), Apfel = new("#8FD63C", Stoff.Gummi),
		Bernstein = new("#FFA338", Stoff.Kandis), KandisRosa = new("#FF86B4", Stoff.Kandis), KandisEis = new("#BDEBFF", Stoff.Kandis),
		KandisWeiss = new("#FFF3E4", Stoff.Kandis), KandisFlieder = new("#C9A4FF", Stoff.Kandis),
		Karamell = new("#D9831F", Stoff.Karamell), Messing = new("#FFC870", Stoff.Metall), Silber = new("#E6E9F0", Stoff.Metall),
		Porzellan = new("#FFFAF2", Stoff.Porzellan), PorzellanBlau = new("#3E7BD6", Stoff.Porzellan),
		Sand = new("#FFE3B0", Stoff.Sand), Baiser = new("#FFF6EA", Stoff.Baiser), Tinte = new("#1C1024", Stoff.Haut);

	/// <summary>Derselbe Farbton in einem anderen Stoff.</summary>
	public static Look In(this Look l, Stoff stoff) => new(l.Rgb, stoff, l.Solid);

	/// <summary>Fünf bunte Streuselfarben, i beliebig.</summary>
	public static Look Streusel(int i, Stoff stoff = Stoff.Guss) =>
		new(new[] { "#FF4F7B", "#FFC93C", "#37B6F6", "#FFFFFF", "#7FD94A", "#B06CFF" }[(i % 6 + 6) % 6], stoff);
}
