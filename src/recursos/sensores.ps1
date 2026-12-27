# Leituras que o próprio Windows entrega, sem instalar nada e sem administrador: SSD, placa de vídeo de qualquer marca e sensor da placa-mãe.
# A temperatura do processador fica de fora: para ler o sensor dele é preciso um driver no núcleo do Windows. Entra no mesmo pacote de monitor.ps1.

$script:CodigoMonitor += @'

namespace CentralDoPC {
// O SSD responde pela saúde e pela temperatura dele mesmo (SMART).
public static class Disco {
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern Microsoft.Win32.SafeHandles.SafeFileHandle CreateFile(string nome, uint acesso, uint partilha, IntPtr s, uint modo, uint f, IntPtr t);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool DeviceIoControl(Microsoft.Win32.SafeHandles.SafeFileHandle h, uint codigo, byte[] de, int tamDe, byte[] para, int tamPara, out int veio, IntPtr o);
    // Acesso zero: só pergunta, não abre o conteúdo do disco. Por isso não precisa de administrador.
    static Microsoft.Win32.SafeHandles.SafeFileHandle Abrir(string nome) { return CreateFile(@"\\.\" + nome, 0, 3, IntPtr.Zero, 3, 0, IntPtr.Zero); }
    public static void Ler(out double temp, out double vida) {
        temp = vida = -1; int r; var n = new byte[12];
        using (var c = Abrir(Environment.SystemDirectory.Substring(0, 2))) if (c.IsInvalid || !DeviceIoControl(c, 0x2D1080, null, 0, n, 12, out r, IntPtr.Zero)) return;
        int numero = BitConverter.ToInt32(n, 4), p; var b = Registro(numero, out p);
        if (b != null) { temp = Boa(BitConverter.ToUInt16(b, p + 1) - 273); if (temp > 0) { vida = b[p + 5]; return; } }
        using (var h = Abrir("PhysicalDrive" + numero)) {
            if (h.IsInvalid) return;
            var q = new byte[12]; q[0] = 52; var o = new byte[512];   // discos que não são NVMe: alguns informam por aqui
            if (DeviceIoControl(h, 0x2D1400, q, 12, o, 512, out r, IntPtr.Zero) && BitConverter.ToUInt16(o, 12) > 0) temp = Boa(BitConverter.ToInt16(o, 26));
        }
    }
    // O registro de saúde de um disco NVMe, ou null se ele não tiver. Os dados começam na posição p.
    public static byte[] Registro(int numero, out int p) {
        int r; p = 0; var b = new byte[560];   // pedido: protocolo NVMe, página 2 do registro de saúde
        foreach (var x in new[] { new[] { 0, 50 }, new[] { 8, 3 }, new[] { 12, 2 }, new[] { 16, 2 }, new[] { 24, 40 }, new[] { 28, 512 } }) BitConverter.GetBytes(x[1]).CopyTo(b, x[0]);
        using (var h = Abrir("PhysicalDrive" + numero)) if (h.IsInvalid || !DeviceIoControl(h, 0x2D1400, b, b.Length, b, b.Length, out r, IntPtr.Zero)) return null;
        p = 8 + BitConverter.ToInt32(b, 24); return p == 48 ? b : null;
    }
    public static double Boa(double c) { return c >= 5 && c <= 125 ? c : -1; }   // fora disso é sensor sem resposta
}

// Temperatura da placa de vídeo pelo Windows: é a mesma do Gerenciador de Tarefas e vale para AMD, Intel e NVIDIA.
class PlacaPeloWindows : IDisposable {
    [StructLayout(LayoutKind.Sequential)] struct Placa { public uint H, Baixo; public int Alto; public uint Telas; public int Mover; }
    [StructLayout(LayoutKind.Sequential)] struct Lista { public uint N; public IntPtr P; }
    [StructLayout(LayoutKind.Sequential)] struct Pergunta { public uint H; public int Tipo; public IntPtr P; public int Tam; }
    [StructLayout(LayoutKind.Sequential)] struct Dados { public uint Indice; public ulong Mem, MemMax, MemMaxOC, Banda, Pcie; public uint Rpm, Forca, Temp; public byte Estado; }
    [DllImport("gdi32.dll")] static extern int D3DKMTEnumAdapters2(ref Lista l);
    [DllImport("gdi32.dll")] static extern int D3DKMTQueryAdapterInfo(ref Pergunta q);
    [DllImport("gdi32.dll")] static extern int D3DKMTCloseAdapter(ref uint h);
    readonly System.Collections.Generic.List<uint> placas = new System.Collections.Generic.List<uint>(); readonly IntPtr mem = Marshal.AllocHGlobal(256);
    public PlacaPeloWindows() {
        try {
            var l = new Lista(); if (D3DKMTEnumAdapters2(ref l) != 0 || l.N == 0) return;
            int t = Marshal.SizeOf(typeof(Placa)); l.P = Marshal.AllocHGlobal(t * (int)l.N);
            if (D3DKMTEnumAdapters2(ref l) == 0) for (int i = 0; i < l.N; i++) placas.Add(((Placa)Marshal.PtrToStructure((IntPtr)(l.P.ToInt64() + i * t), typeof(Placa))).H);
            Marshal.FreeHGlobal(l.P);
        } catch (EntryPointNotFoundException) { }   // Windows antigo
    }
    public void Ler(Leitura l) {
        int t = Marshal.SizeOf(typeof(Dados));
        foreach (uint h in placas) {
            for (int i = 0; i < t; i++) Marshal.WriteByte(mem, i, 0);
            var q = new Pergunta { H = h, Tipo = 62, P = mem, Tam = t }; if (D3DKMTQueryAdapterInfo(ref q) != 0) continue;
            var d = (Dados)Marshal.PtrToStructure(mem, typeof(Dados)); double c = Disco.Boa(d.Temp / 10.0);
            if (c > l.Temp) { l.Temp = c; if (d.Rpm > 0) l.Rpm = d.Rpm; }   // com duas placas, vale a mais quente
        }
    }
    public void Dispose() { for (int i = 0; i < placas.Count; i++) { uint h = placas[i]; D3DKMTCloseAdapter(ref h); } placas.Clear(); Marshal.FreeHGlobal(mem); }
}

// Contadores de desempenho do Windows com várias instâncias de uma vez.
class Contadores : IDisposable {
    [DllImport("pdh.dll", CharSet = CharSet.Unicode)] static extern int PdhOpenQueryW(string f, IntPtr u, out IntPtr q);
    [DllImport("pdh.dll", CharSet = CharSet.Unicode)] static extern int PdhAddEnglishCounterW(IntPtr q, string c, IntPtr u, out IntPtr h);
    [DllImport("pdh.dll")] static extern int PdhCollectQueryData(IntPtr q);
    [DllImport("pdh.dll")] static extern int PdhCloseQuery(IntPtr q);
    [DllImport("pdh.dll", CharSet = CharSet.Unicode)] static extern int PdhGetFormattedCounterArrayW(IntPtr h, uint f, ref int tam, out int n, IntPtr p);
    IntPtr q, h;
    public Contadores(string caminho) { if (PdhOpenQueryW(null, IntPtr.Zero, out q) != 0) { q = IntPtr.Zero; return; } if (PdhAddEnglishCounterW(q, caminho, IntPtr.Zero, out h) != 0) Dispose(); else PdhCollectQueryData(q); }
    void Cada(Action<string, double> fazer) {
        if (q == IntPtr.Zero || PdhCollectQueryData(q) != 0) return;
        int tam = 0, n; PdhGetFormattedCounterArrayW(h, 0x200, ref tam, out n, IntPtr.Zero); if (tam <= 0) return;
        var p = Marshal.AllocHGlobal(tam);
        try { if (PdhGetFormattedCounterArrayW(h, 0x200, ref tam, out n, p) == 0) for (int i = 0; i < n; i++) { var x = (IntPtr)(p.ToInt64() + i * 24); if (Marshal.ReadInt32(x, 8) <= 1) fazer(Marshal.PtrToStringUni(Marshal.ReadIntPtr(x)), BitConverter.Int64BitsToDouble(Marshal.ReadInt64(x, 16))); } }
        finally { Marshal.FreeHGlobal(p); }
    }
    // Soma os programas em cada parte da placa e devolve a parte mais ocupada, como faz o Gerenciador de Tarefas.
    public double PlacaDeVideo() {
        var partes = new System.Collections.Generic.Dictionary<string, double>(); double maior = -1;
        Cada((nome, v) => { int i = nome.IndexOf("luid"); if (i < 0) return; double s; partes.TryGetValue(nome.Substring(i), out s); partes[nome.Substring(i)] = s + v; });
        foreach (double v in partes.Values) maior = Math.Max(maior, v);
        return Math.Min(100, maior);
    }
    public double Maior() { double m = -1; Cada((nome, v) => m = Math.Max(m, v)); return m; }
    public void Dispose() { if (q != IntPtr.Zero) PdhCloseQuery(q); q = IntPtr.Zero; }
}

// Muitas placas-mãe devolvem sempre o mesmo número inventado. O sensor só vale depois de mudar pelo menos uma vez.
public class SensorDoSistema {
    double primeiro = -1; bool vivo;
    public double Conferir(double kelvin) {
        double c = Disco.Boa(kelvin - 273); if (c < 0) return -1;
        if (primeiro < 0) primeiro = c; else if (c != primeiro) vivo = true;
        return vivo ? c : -1;
    }
}
}
'@
