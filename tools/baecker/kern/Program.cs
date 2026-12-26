using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Numerics;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.Json;
using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.CSharp;

namespace Baecker;

/// <summary>Aufruf (macht tools/werk.sh): dotnet baecker.dll projektordner bereich [name ...]
/// Übersetzt modelle/bereich.cs für sich allein im Speicher, backt und schreibt build/netze/*.netz.</summary>
static class Program
{
	const string Head = "global using System; global using System.Linq; global using System.Numerics; global using System.Collections.Generic; global using Baecker; global using static Baecker.M; global using static Baecker.Shapes; global using static Baecker.Bits;";

	static int Main(string[] args)
	{
		Console.OutputEncoding = Encoding.UTF8;
		try { Process.GetCurrentProcess().PriorityClass = ProcessPriorityClass.BelowNormal; } catch (Exception) { }
		string root = args[0], area = args[1], to = Path.Combine(root, "build", "netze");
		Directory.CreateDirectory(to);
		if (area == "stoffe") { Textures.Write(Path.Combine(to, "stoffe.bin")); return 0; }
		var code = Compile(Path.Combine(root, "tools", "baecker", "modelle"), area);
		if (code == null) return 1;
		var jobs = new Dictionary<string, MethodInfo>();
		foreach (var m in code.GetTypes().SelectMany(t => t.GetMethods(BindingFlags.Static | BindingFlags.Public | BindingFlags.NonPublic)))
		{
			string name = m.GetCustomAttribute<ModelAttribute>()?.Name ?? m.GetCustomAttribute<LandAttribute>()?.Name;
			if (name != null && !jobs.TryAdd(name, m)) { Console.WriteLine($"FEHLER: {name} ist doppelt"); return 1; }
		}
		var want = args.Skip(2).ToArray();
		foreach (string w in want.Where(w => !jobs.ContainsKey(w))) Console.WriteLine($"FEHLER: {area} kennt kein {w}. Vorhanden: {string.Join(" ", jobs.Keys)}");
		var done = new List<string>();
		int bad = 0;
		foreach (var (name, method) in jobs)
		{
			if (want.Length > 0 && !want.Contains(name)) continue;
			var sw = Stopwatch.StartNew();
			try
			{
				string owner = Path.Combine(to, name + ".von");
				if (File.Exists(owner) && File.ReadAllText(owner) != area) Console.WriteLine($"ACHTUNG: {name} gab es schon in {File.ReadAllText(owner)}, wird überschrieben");
				File.WriteAllText(owner, area);
				var result = method.Invoke(null, null);
				Baked b;
				if (result is Land land) b = Bakery.Bake(name, land);
				else
				{
					var model = result as Model ?? new Model((Form)result);
					var a = method.GetCustomAttribute<ModelAttribute>();
					if (a.Tris > 0) model.Tris = a.Tris;
					if (a.Cell > 0) model.Cell = a.Cell;
					if (a.Collide != Collide.Mesh) model.Collide = a.Collide;
					b = Bakery.Bake(name, model);
				}
				Output.Write(Path.Combine(to, name + ".netz"), b);
				done.Add(name);
				var t = b.Tiles;
				string lods = b.IsLand ? $"{t.Count} Stücke" : "LOD " + string.Join("/", t[0].Lods.Select(l => l.index.Length / 3));
				string spots = b.Spots.Count == 0 ? "" : ", " + string.Join(" ", b.Spots.Select(s => $"{s.Key}={s.Value.Count}"));
				Console.WriteLine($"{name}: {t.Sum(x => x.I.Length / 3)} Dreiecke, {t.Sum(x => x.P.Length)} Punkte, {lods}, Kollision {b.Walk.Sum(w => w.Length / 3)}{spots}, {b.Note}, {sw.ElapsedMilliseconds} ms");
			}
			catch (Exception e)
			{
				var x = e is TargetInvocationException ? e.InnerException : e is AggregateException g ? g.InnerExceptions[0] : e;
				Console.WriteLine($"FEHLER bei {name}: {x.Message}\n" + string.Join("\n", (x.StackTrace ?? "").Split('\n').Take(4)));
				bad++;
			}
		}
		File.WriteAllText(Path.Combine(to, $"_{area}.txt"), string.Join("\n", done));
		return bad > 0 ? 1 : 0;
	}

	static Assembly Compile(string dir, string area)
	{
		string main = Path.Combine(dir, area + ".cs");
		if (!File.Exists(main)) { Console.WriteLine($"FEHLER: {main} fehlt"); return null; }
		var files = new List<string> { main };
		files.AddRange(Directory.GetFiles(dir, area + "_*.cs"));
		var trees = files.Select(f => CSharpSyntaxTree.ParseText(File.ReadAllText(f), path: Path.GetFileName(f), encoding: Encoding.UTF8)).Append(CSharpSyntaxTree.ParseText(Head)).ToArray();
		var refs = ((string)AppContext.GetData("TRUSTED_PLATFORM_ASSEMBLIES")).Split(Path.PathSeparator).Where(p => p.Contains("Microsoft.NETCore.App")).Append(typeof(Program).Assembly.Location)
			.Select(p => MetadataReference.CreateFromFile(p));
		var comp = CSharpCompilation.Create(area, trees, refs, new CSharpCompilationOptions(OutputKind.DynamicallyLinkedLibrary, optimizationLevel: OptimizationLevel.Release));
		using var ms = new MemoryStream();
		var r = comp.Emit(ms);
		foreach (var d in r.Diagnostics.Where(d => d.Severity == DiagnosticSeverity.Error).Take(12))
		{
			var pos = d.Location.GetLineSpan();
			Console.WriteLine($"FEHLER {pos.Path}:{pos.StartLinePosition.Line + 1}:{pos.StartLinePosition.Character + 1} {d.GetMessage()}");
		}
		return r.Success ? Assembly.Load(ms.ToArray()) : null;
	}
}

/// <summary>Zwischenformat: "NETZ", Länge des JSON-Kopfs, Kopf, dann die Rohdaten. Gelesen von tools/netze_einlesen.gd.</summary>
static class Output
{
	public static void Write(string file, Baked b)
	{
		using var data = new MemoryStream();
		int[] Put<T>(T[] a) where T : struct
		{
			int at = (int)data.Position;
			data.Write(MemoryMarshal.AsBytes<T>(a));
			return new[] { at, (int)data.Position };
		}
		static int[] Flip(int[] i) // Godot: vorne = im Uhrzeigersinn
		{
			var o = new int[i.Length];
			for (int t = 0; t < i.Length; t += 3) { o[t] = i[t]; o[t + 1] = i[t + 2]; o[t + 2] = i[t + 1]; }
			return o;
		}
		static float[] Matrix(Place p)
		{
			Vector3 x = Vector3.Transform(Vector3.UnitX, p.Rot) * p.Scale, y = Vector3.Transform(Vector3.UnitY, p.Rot) * p.Scale, z = Vector3.Transform(Vector3.UnitZ, p.Rot) * p.Scale;
			return new[] { x.X, x.Y, x.Z, y.X, y.Y, y.Z, z.X, z.Y, z.Z, p.Pos.X, p.Pos.Y, p.Pos.Z };
		}
		var head = new Dictionary<string, object>
		{
			["land"] = b.IsLand, ["tint"] = b.Tint,
			["tiles"] = b.Tiles.Select(m => new Dictionary<string, object>
			{
				["p"] = Put(m.P), ["n"] = Put(m.N), ["c"] = Put(m.C), ["x"] = Put(m.X), ["i"] = Put(Flip(m.I)),
				["lods"] = m.Lods.Select(l => new object[] { l.error, Put(Flip(l.index)) }).ToArray(),
			}).ToArray(),
			["walk"] = b.Walk.Select(w => Put(w)).ToArray(),
			["hull"] = b.Hull == null ? null : Put(b.Hull),
			["spots"] = b.Spots.ToDictionary(s => s.Key, s => Put(s.Value.SelectMany(Matrix).ToArray())),
			["points"] = b.Points.ToDictionary(p => p.Key, p => Put(Matrix(p.Value))),
		};
		var json = JsonSerializer.SerializeToUtf8Bytes(head);
		using var f = File.Create(file);
		f.Write(Encoding.ASCII.GetBytes("NETZ"));
		f.Write(BitConverter.GetBytes(json.Length));
		f.Write(json);
		data.WriteTo(f);
	}
}
