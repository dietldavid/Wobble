using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.CSharp;
namespace Baecker;
static class Program {
  static int Main(string[] args) {
    var sw = Stopwatch.StartNew();
    var tpa = ((string)AppContext.GetData("TRUSTED_PLATFORM_ASSEMBLIES")).Split(';').Where(p => p.Contains("Microsoft.NETCore.App")).ToArray();
    var refs = tpa.Select(p => MetadataReference.CreateFromFile(p)).ToList();
    var src = "using System; public static class A { public static float F(float x) => MathF.Sin(x)*2; }";
    var tree = CSharpSyntaxTree.ParseText(src);
    var comp = CSharpCompilation.Create("m", new[]{tree}, refs, new CSharpCompilationOptions(OutputKind.DynamicallyLinkedLibrary, optimizationLevel: OptimizationLevel.Release, allowUnsafe:true));
    var ms = new MemoryStream();
    var r = comp.Emit(ms);
    Console.WriteLine($"{r.Success} {sw.ElapsedMilliseconds} ms, start {(DateTime.Now-Process.GetCurrentProcess().StartTime).TotalMilliseconds} ms");
    return 0;
  }
}
