using System.Diagnostics;
using System.Globalization;
using System.Text;
using Klang;

// Aufruf: klang.dll <projektordner> musik|toene [namen...]   (ohne Namen: alles)
CultureInfo.CurrentCulture = CultureInfo.InvariantCulture;
Console.OutputEncoding = Encoding.UTF8;
try { Process.GetCurrentProcess().PriorityClass = ProcessPriorityClass.BelowNormal; } catch { }
var root = args[0];
var what = args.Length > 1 ? args[1] : "musik";
var names = args.Skip(2).ToArray();
var temp = Environment.GetEnvironmentVariable("KLANG_ABLAGE") ?? Path.Combine(root, "build", "klang"); // je Aufruf eine eigene, damit mehrere zugleich laufen können
Directory.CreateDirectory(temp);
Directory.CreateDirectory(Path.Combine(root, "shots"));
Directory.CreateDirectory(Path.Combine(root, "audio", "becken"));
return what switch { "musik" => Backen.Musik(root, temp, names), "toene" => Backen.Toene(root, temp, names), "messe" => Backen.Messe(names), "liste" => Backen.Liste(), "stimmen" => Backen.Stimmen(), _ => 1 };
