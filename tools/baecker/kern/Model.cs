using System;
using System.Collections.Generic;
using System.Numerics;

namespace Baecker;

public enum Collide { Mesh, Hull, None }

/// <summary>Lage eines Punktes: Ort, Drehung, Größe.</summary>
public readonly record struct Place(Vector3 Pos, Quaternion Rot, float Scale)
{
	public static Place At(float x, float y, float z) => new(new Vector3(x, y, z), Quaternion.Identity, 1);
	public static Place At(Vector3 p) => new(p, Quaternion.Identity, 1);
	/// <summary>Y zeigt nach up, dazu um yaw Grad gedreht.</summary>
	public static Place At(Vector3 p, Vector3 up, float yaw = 0, float scale = 1) =>
		new(p, M.Upright(up) * Quaternion.CreateFromAxisAngle(Vector3.UnitY, M.Rad(yaw)), scale);
}

/// <summary>Meldet eine Methode ohne Parameter als Modell an. Sie liefert Form oder Model.</summary>
[AttributeUsage(AttributeTargets.Method, AllowMultiple = false)]
public sealed class ModelAttribute : Attribute
{
	public readonly string Name;
	public int Tris; public float Cell; public Collide Collide;
	public ModelAttribute(string name) { Name = name; }
}

/// <summary>Meldet eine Methode ohne Parameter als Gelände an. Sie liefert Land.</summary>
[AttributeUsage(AttributeTargets.Method, AllowMultiple = false)]
public sealed class LandAttribute : Attribute
{
	public readonly string Name;
	public LandAttribute(string name) { Name = name; }
}

public sealed class Model
{
	public Form Form;
	public int Tris = 2500; // Obergrenze nah an der Kamera; LOD-Stufen kommen von selbst dazu
	public float Cell; // Netzweite beim Abtasten, 0 = Größe / 110
	public float Error; // so viel darf die Vereinfachung abweichen, wenn Tris schon erreicht ist; 0 = Cell * 0.08
	public float Crease = 38; // Grad: ab diesem Knick harte Kante
	public float Thick; // ab dieser Dicke (m) scheint kein Licht mehr durch, 0 = halbe mittlere Größe
	public bool Ground = true; // steht auf dem Boden: unten dunkler
	public Collide Collide = Collide.Mesh;
	public int Walk = 700; // Obergrenze für das Kollisionsnetz
	public string Tint; // "#RRGGBB": Farbe der einfärbbaren Stellen, solange im Spiel keine andere gesetzt wird
	public Vector3 Pivot; // dieser Ort wird Ursprung (Drehpunkt beweglicher Teile)
	public readonly Dictionary<string, Place> Points = new(); // benannte Stellen, in Koordinaten vor Pivot
	public Model(Form form) { Form = form; }
	public static implicit operator Model(Form f) => new(f);
}

/// <summary>Streupunkte auf einem Gelände.</summary>
public sealed class Strew
{
	public float Dist = 1; // Mindestabstand untereinander
	public Func<Hit, bool> Where; // h.P Ort, h.N Normale
	public Func<Hit, float> Size; // zusätzlicher Größenfaktor je Stelle
	public float Small = 0.8f, Big = 1.25f; // zufällige Größe
	public float Align = 1; // 1 = steht senkrecht auf der Fläche, 0 = immer aufrecht
	public float Sink = 0.03f; // so tief steckt es im Boden (m, mal Größe)
	public float Tilt; // zufällig gekippt, Grad
	public float Free; // hält diesen Umkreis für spätere Listen frei
	public int Most = 3000;
}

public sealed class Land
{
	public Form Form;
	public Box3 Bounds; // außerhalb wird abgeschnitten, Schnittflächen am Rand und unten entfallen
	public float Cell = 0.35f; // Netzweite
	public float Error = 0.035f; // Abweichung der Vereinfachung in m
	public int Tris = 60000; // Obergrenze für das ganze Gelände
	public float Tile = 32;
	public float Crease = 38;
	public float Reach = 3.5f; // Umkreis für die Verdeckung (AO)
	public float Thick = 2.5f;
	public float WalkError = 0.06f; // Abweichung des Kollisionsnetzes
	public readonly Dictionary<string, Strew> Spots = new();
	public readonly Dictionary<string, List<Place>> Rows = new(); // selbst gesetzte Stellen, im Spiel ebenfalls über Konfekt.spots
	public readonly Dictionary<string, Place> Points = new();

	public Land(Form form, Vector3 min, Vector3 max) { Form = form; Bounds = new Box3(min, max); }

	/// <summary>Stelle auf dem Boden senkrecht unter from.</summary>
	public Place Drop(Vector3 from, float yaw = 0)
	{
		var h = Form.Ray(from, -Vector3.UnitY, from.Y - Bounds.Min.Y) ?? throw new Exception($"Kein Boden unter {from}");
		return Place.At(h.P, Vector3.UnitY, yaw);
	}
}
