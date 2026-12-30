# Animações de carregamento: uma cena para cada tipo de trabalho, desenhada em vetor nas cores do tema.

# Para criar uma cena: escreva o desenho em Cenas, inclua no Desenhar e ligue a uma tarefa em src/telas/cenas.ps1.
$script:CodigoVisual += @'

namespace CentralDoPC {
// Um relógio só para tudo o que se mexe. Pausa o que não está à vista e respeita quem desligou as animações no Windows.
public static class Ritmo {
    [DllImport("user32.dll")] static extern bool SystemParametersInfo(int a, int b, out bool c, int d);
    static readonly System.Collections.Generic.List<Control> vivos = new System.Collections.Generic.List<Control>();
    static readonly System.Diagnostics.Stopwatch relogio = System.Diagnostics.Stopwatch.StartNew(); static Timer t;
    public static bool Parado; public static int Quadros;
    public static double Agora { get { return Parado ? 0 : relogio.Elapsed.TotalSeconds; } }
    public static int Vivos { get { return vivos.Count; } }
    public static bool Ligado { get { bool sim; return !SystemParametersInfo(0x1042, 0, out sim, 0) || sim; } }
    static bool ligado = true;
    public static void Entrar(Control c) {
        if (vivos.Contains(c)) return;
        if (vivos.Count == 0) { bool sim; if (SystemParametersInfo(0x1042, 0, out sim, 0)) ligado = sim; }
        vivos.Add(c); if (t == null) { t = new Timer(); t.Interval = 40; t.Tick += delegate { Bater(); }; }
        t.Enabled = true;
    }
    public static void Sair(Control c) { vivos.Remove(c); if (vivos.Count == 0 && t != null) t.Enabled = false; }
    static void Bater() {
        foreach (var c in vivos.ToArray()) {
            var f = c.FindForm(); if (f == null || !c.IsHandleCreated || !c.Visible || f.WindowState == FormWindowState.Minimized) continue;
            var n = c as Cena; if (n != null) { n.Bater(ligado); continue; }
            if (ligado) { Quadros++; c.Invalidate(); }
        }
    }
}

public static class Cenas {
    static Color A { get { return Tema.Destaque; } }
    static Color S { get { return Tema.Mistura(Tema.Suave, Tema.Cartao, .75); } }
    static Color B { get { return Tema.Mistura(Tema.Suave, Tema.Cartao, .32); } }
    static Color V { get { return Tema.Escuro ? Color.FromArgb(76, 203, 138) : Color.FromArgb(23, 113, 63); } }
    static Color O { get { return Tema.Escuro ? Color.FromArgb(242, 188, 75) : Color.FromArgb(176, 112, 0); } }
    static Color R { get { return Tema.Escuro ? Color.FromArgb(255, 123, 123) : Color.FromArgb(192, 43, 43); } }
    static Color M(Color c, double p) { return Tema.Mistura(c, Tema.Cartao, Lim(p)); }
    static Color Op(Color c, double a) { return Color.FromArgb((int)(255 * Lim(a)), c); }
    static double Lim(double x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
    static double Vai(double t, double dura, double fase) { double x = t / dura + fase; return x - Math.Floor(x); }   // de 0 a 1, sem parar
    static double Onda(double x) { return .5 - .5 * Math.Cos(x * 2 * Math.PI); }
    static double Macio(double x) { x = Lim(x); return x * x * (3 - 2 * x); }
    static double Perto(double x, double meio, double raio) { double d = Math.Abs(x - meio); d = Math.Min(d, 1 - d); return Macio(1 - d / raio); }
    static double Sorte(int n) { double x = Math.Sin(n * 127.1 + 3.7) * 43758.5453; return x - Math.Floor(x); }

    static void L(Graphics g, Color c, double w, params double[] p) {
        using (var n = new Pen(c, (float)w) { StartCap = LineCap.Round, EndCap = LineCap.Round, LineJoin = LineJoin.Round }) { var q = new PointF[p.Length / 2]; for (int i = 0; i < q.Length; i++) q[i] = new PointF((float)p[2 * i], (float)p[2 * i + 1]); g.DrawLines(n, q); }
    }
    static void Cx(Graphics g, double x, double y, double w, double h, double r, Color fundo, Color borda, double lw) {
        using (var p = Tema.Redondo(new RectangleF((float)x, (float)y, (float)w, (float)h), (float)r)) {
            if (fundo != Color.Empty) using (var b = new SolidBrush(fundo)) g.FillPath(b, p);
            if (borda != Color.Empty) using (var n = new Pen(borda, (float)lw)) g.DrawPath(n, p); }
    }
    static void Bola(Graphics g, double x, double y, double r, Color c) { if (r > .1) using (var b = new SolidBrush(c)) g.FillEllipse(b, (float)(x - r), (float)(y - r), (float)(2 * r), (float)(2 * r)); }
    static void Anel(Graphics g, double x, double y, double r, Color c, double w) { Oval(g, x, y, r, r, c, w); }
    static void Oval(Graphics g, double x, double y, double rx, double ry, Color c, double w) { if (rx > .3 && ry > .3) using (var n = new Pen(c, (float)w)) g.DrawEllipse(n, (float)(x - rx), (float)(y - ry), (float)(2 * rx), (float)(2 * ry)); }
    static void Arco(Graphics g, double x, double y, double r, double de, double quanto, Color c, double w) { if (r > .3 && Math.Abs(quanto) > .5) using (var n = new Pen(c, (float)w) { StartCap = LineCap.Round, EndCap = LineCap.Round }) g.DrawArc(n, (float)(x - r), (float)(y - r), (float)(2 * r), (float)(2 * r), (float)de, (float)quanto); }
    static void Forma(Graphics g, Color c, params double[] p) { using (var b = new SolidBrush(c)) { var q = new PointF[p.Length / 2]; for (int i = 0; i < q.Length; i++) q[i] = new PointF((float)p[2 * i], (float)p[2 * i + 1]); g.FillPolygon(b, q); } }
    static void Certo(Graphics g, double x, double y, double r, double quanto) { quanto = Macio(quanto); if (quanto < .05) return; r *= quanto; Bola(g, x, y, r, V); L(g, Tema.Cartao, r * .3, x - r * .42, y + r * .02, x - r * .1, y + r * .36, x + r * .46, y - r * .34); }
    static void Girado(Graphics g, double x, double y, double graus, double escala, Action faz) { var s = g.Save(); g.TranslateTransform((float)x, (float)y); g.RotateTransform((float)graus); g.ScaleTransform((float)escala, (float)escala); try { faz(); } finally { g.Restore(s); } }

    // --- peças usadas em mais de uma cena ---
    static void Ventoinha(Graphics g, double x, double y, double r, double graus, Color c) {
        Bola(g, x, y, r, M(c, .14)); Anel(g, x, y, r, M(c, .7), r * .1);
        for (int i = 0; i < 5; i++) Girado(g, x, y, graus + i * 72, r / 10, delegate { using (var p = new GraphicsPath()) { p.AddBezier(1.5f, -1.5f, 3f, -8f, 7f, -8f, 7.6f, -4f); p.AddBezier(7.6f, -4f, 6f, -4.5f, 4f, -2f, 2f, .5f); p.CloseFigure(); using (var b = new SolidBrush(M(c, .8))) g.FillPath(b, p); } });
        Bola(g, x, y, r * .24, c);
    }
    static void Processador(Graphics g, double x, double y, double q, double forca, double t) {
        for (int i = 0; i < 4; i++) { double d = q * (.2 + .2 * i), a = .35 + .65 * forca * Onda(t * .9 + i * .25); foreach (int s in new[] { 0, 1 }) { double k = s == 0 ? -q * .14 : q; L(g, M(A, a), q * .05, x + k, y + d, x + k + q * .14, y + d); L(g, M(A, a), q * .05, x + d, y + k, x + d, y + k + q * .14); } }
        Cx(g, x, y, q, q, q * .13, M(A, .1 + .14 * forca), M(A, .55 + .45 * forca), q * .045);
        double n = q * (.4 + .06 * Onda(t * 1.1) * forca); Cx(g, x + (q - n) / 2, y + (q - n) / 2, n, n, q * .07, M(A, .35 + .6 * forca * Onda(t * 1.1)), Color.Empty, 0);
    }
    // Pente deitado. acesa(i) diz a cor de cada chip.
    static void Pente(Graphics g, double x, double y, double w, double h, int chips, Func<int, Color> acesa) {
        Cx(g, x, y, w, h * .82, h * .09, M(A, .12), M(A, .6), h * .035); double p = w / chips;
        for (int i = 0; i < chips; i++) Cx(g, x + i * p + p * .16, y + h * .15, p * .68, h * .5, h * .05, acesa(i), Color.Empty, 0);
        int n = (int)(w / (h * .12)); for (int i = 1; i < n; i++) if (i != n * 2 / 5) L(g, M(O, .75), h * .045, x + i * w / n, y + h * .87, x + i * w / n, y + h * .97);
    }
    static void Prato(Graphics g, double x, double y, double r, double t) {
        Bola(g, x, y, r, M(A, .12)); Anel(g, x, y, r, M(A, .65), r * .04);
        for (int i = 1; i < 4; i++) Anel(g, x, y, r * (.3 + .17 * i), M(A, .25), r * .02);
        for (int i = 0; i < 5; i++) Arco(g, x, y, r * (.47 + .12 * (i % 4)), t * 260 + i * 83, 26 + 14 * (i % 3), Op(A, .85), r * .055);
        Bola(g, x, y, r * .22, M(A, .5)); Bola(g, x, y, r * .08, Tema.Cartao);
        double a = (198 + 22 * Math.Sin(t * 2.3) + 9 * Math.Sin(t * 5.9)) * Math.PI / 180, bx = x + r * 1.12, by = y + r * .86, px = bx + Math.Cos(a) * r * 1.02, py = by + Math.Sin(a) * r * 1.02;
        L(g, Tema.Suave, r * .075, bx, by, px, py); Bola(g, bx, by, r * .14, Tema.Suave); Bola(g, px, py, r * .07, O);
    }
    static void Lupa(Graphics g, double x, double y, double r) { L(g, Tema.Suave, r * .24, x + r * .74, y + r * .74, x + r * 1.55, y + r * 1.55); Bola(g, x, y, r, Op(Tema.Destaque, .13)); Anel(g, x, y, r, Tema.Texto, r * .13); Arco(g, x, y, r * .7, 200, 50, Op(Tema.Texto, .5), r * .09); }

    // --- cenas, em um quadro de 320 x 150 ---

    // O pacote sai do PC, passa pelo roteador e chega ao mundo. Modo: ping, baixar, enviar ou nada (procurando).
    static void Rede(Graphics g, double t, string modo) {
        double u = Vai(t, 1.7, 0), y = 86; bool ping = modo == "ping", fluxo = modo == "baixar" || modo == "enviar";
        L(g, B, 2, 84, y, 238, y);
        for (int i = 0; i < 12; i++) L(g, Op(A, modo == "" ? .2 + .5 * Onda(Vai(t, 1.4, -i / 12.0)) : .22), 2, 88 + i * 12.6, y, 92 + i * 12.6, y);
        if (ping) {
            bool volta = u > .5; double k = volta ? 1 - Macio((u - .54) / .4) : Macio(u / .42), x = 84 + 154 * k; Color c = volta ? V : A;
            for (int i = 4; i >= 0; i--) Cx(g, x - 5 + (volta ? 1 : -1) * i * 7, y - 5 + i * .6, 10 - i * 1.2, 10 - i * 1.2, 3, Op(c, i == 0 ? 1 : .32 - i * .06), Color.Empty, 0);
        }
        if (fluxo) for (int i = 0; i < 13; i++) {
            double k = Vai(t, .85 + .5 * Sorte(i), Sorte(i + 40)); if (modo == "baixar") k = 1 - k; double x = 84 + 154 * k, a = Math.Min(1, 7 * Math.Min(k, 1 - k));
            Cx(g, x - 4, y - 4 + (i % 3 - 1) * 9, 8, 8, 2.5, Op(modo == "baixar" ? A : O, a), Color.Empty, 0);
        }
        // PC
        double chegou = ping ? Perto(u, .97, .16) : fluxo ? .5 : 0;
        Cx(g, 14, 48, 70, 48, 6, M(A, .1 + .12 * chegou), M(A, .65 + .35 * chegou), 2.2); L(g, S, 2.4, 49, 96, 49, 107); L(g, S, 2.6, 34, 108, 64, 108);
        for (int i = 0; i < 6; i++) { double h = 5 + 22 * Onda(Vai(t, fluxo ? .8 : 1.7, i * .17)) * (modo == "" ? .3 : 1); Cx(g, 22 + i * 9.4, 88 - h, 6, h, 1.5, M(modo == "enviar" ? O : A, .75), Color.Empty, 0); }
        // roteador, por cima dos pacotes
        for (int i = 0; i < 3; i++) Arco(g, 161, 52, 9 + i * 8, 218, 104, Op(A, .15 + .85 * Onda(Vai(t, 1.3, -i * .17))), 2.4);
        L(g, S, 2.6, 143, 74, 137, 52); L(g, S, 2.6, 179, 74, 185, 52); Cx(g, 130, 74, 62, 24, 6, Tema.Cartao, S, 2.2); Cx(g, 130, 74, 62, 24, 6, Op(A, .1), Color.Empty, 0);
        for (int i = 0; i < 4; i++) Bola(g, 142 + i * 12.6, 86, 2.3, M(V, .25 + .75 * (Sorte((int)(t * (fluxo ? 11 : 4)) * 4 + i) > .45 ? 1 : 0)));
        // mundo girando
        double bate = ping ? Perto(u, .48, .14) : 0, gx = 272, gy = 74, r = 34;
        if (bate > 0) Anel(g, gx, gy, r + 3 + 9 * Vai(u, .28, -.36 / .28), Op(V, bate * .7), 2);
        Bola(g, gx, gy, r, M(A, .1 + .12 * bate)); for (int i = 0; i < 4; i++) { double c = Math.Cos((Vai(t, 5, 0) + i) * Math.PI / 4); Oval(g, gx, gy, r * Math.Abs(c), r, M(A, .5), 1.6); }
        L(g, M(A, .5), 1.6, gx - r, gy, gx + r, gy); foreach (int k in new[] { -1, 1 }) { double w = r * .86; L(g, M(A, .5), 1.6, gx - w, gy + k * 17, gx + w, gy + k * 17); }
        Anel(g, gx, gy, r, A, 2.4);
    }

    // A lupa passeia pela placa-mãe e marca cada peça olhada.
    static void Pecas(Graphics g, double t) {
        double u = Vai(t, 6.4, 0) * 5; int qual = (int)u; double f = u - qual;
        Func<int, double> luz = i => i == qual ? Math.Min(1, Math.Min(f * 5, (1 - f) * 5)) : 0; Func<int, double> ok = i => qual == 4 ? 1 - Macio((f - .6) / .4) : i < qual ? 1 : i == qual ? (f - .62) / .2 : 0;
        Cx(g, 38, 5, 244, 140, 11, M(A, .05), B, 2); foreach (int i in new[] { 0, 1, 2, 3 }) Anel(g, i % 2 == 0 ? 49 : 271, i < 2 ? 16 : 134, 3.2, B, 1.6);
        // trilhas com luz correndo do processador para cada peça
        var trilhas = new[] { new double[] { 158, 44, 190, 44 }, new double[] { 128, 72, 128, 96 }, new double[] { 158, 62, 174, 62, 174, 116, 198, 116 }, new double[] { 104, 50, 62, 50 }, new double[] { 104, 38, 80, 38, 80, 20 } };
        for (int i = 0; i < trilhas.Length; i++) for (int k = -1; k < 2; k++) {
            var p = (double[])trilhas[i].Clone(); double ex = i == 1 ? 5 : 0, ey = i == 1 ? 0 : 4; for (int j = 0; j < p.Length; j += 2) { p[j] += k * ex; p[j + 1] += k * ey; }
            L(g, B, 1.4, p); double tot = 0, anda = Vai(t, 1.1 + .13 * i, Sorte(i * 3 + k + 5)); for (int j = 2; j < p.Length; j += 2) tot += Math.Abs(p[j] - p[j - 2]) + Math.Abs(p[j + 1] - p[j - 1]);
            anda *= tot; for (int j = 2; j < p.Length; j += 2) { double d = Math.Abs(p[j] - p[j - 2]) + Math.Abs(p[j + 1] - p[j - 1]); if (anda <= d) { Bola(g, p[j - 2] + (p[j] - p[j - 2]) * anda / d, p[j - 1] + (p[j + 1] - p[j - 1]) * anda / d, 2, A); break; } anda -= d; } }
        Cx(g, 46, 32, 16, 36, 3, M(A, .1), S, 1.6); L(g, S, 1.6, 50, 42, 58, 42); L(g, S, 1.6, 50, 50, 58, 50); L(g, S, 1.6, 50, 58, 58, 58);
        Processador(g, 109, 28, 42, .35 + .65 * luz(0), t);
        for (int i = 0; i < 2; i++) { int n = i; Girado(g, 216 + i * 25, 20, 90, 1, delegate { Pente(g, 0, 0, 70, 19, 4, k => M(A, .3 + .65 * (.25 + .75 * luz(1)) * Onda(Vai(t, 1.2, -k * .2 - n * .4)))); }); }
        Cx(g, 58, 99, 118, 36, 6, M(A, .1 + .14 * luz(2)), M(A, .55 + .45 * luz(2)), 2); foreach (int i in new[] { 0, 1 }) Ventoinha(g, 86 + i * 34, 117, 14, t * 330 + i * 40, M(A, .6 + .4 * luz(2))); L(g, S, 2, 143, 108, 168, 108); L(g, S, 2, 143, 117, 168, 117); L(g, S, 2, 143, 126, 168, 126);
        Cx(g, 198, 106, 74, 21, 4, M(A, .1 + .14 * luz(3)), M(A, .55 + .45 * luz(3)), 2); for (int i = 0; i < 3; i++) Cx(g, 205 + i * 22, 111, 16, 11, 2, M(A, .3 + .6 * (.25 + .75 * luz(3)) * Onda(Vai(t, .9, -i * .22))), Color.Empty, 0);
        Certo(g, 151, 28, 8, ok(0)); Certo(g, 241, 19, 8, ok(1)); Certo(g, 176, 100, 8, ok(2)); Certo(g, 272, 106, 8, ok(3));
        double[] lx = { 130, 214, 104, 234, 290 }, ly = { 49, 54, 116, 116, 158 }; int de = qual == 0 ? 0 : qual - 1; double m = qual == 0 ? 1 : Macio(f / .3);
        if (qual == 4) { m = Macio(f / .3); if (m >= 1) return; }
        Lupa(g, qual == 4 ? 234 + m * 60 : lx[de] + (lx[qual] - lx[de]) * m + 5 * Math.Cos(t * 3), qual == 4 ? 116 + m * 50 : ly[de] + (ly[qual] - ly[de]) * m + 4 * Math.Sin(t * 3), 15 * (qual == 4 ? 1 - m : qual == 0 ? Macio(f / .15) : 1));
    }

    // Uma onda grava (azul) e a seguinte confere (verde). Com defeito, a célula ruim fica vermelha.
    static void Memoria(Graphics g, double t, string modo) {
        double u = Vai(t, 3, 0) * 2; bool confere = u >= 1; double frente = (u % 1) * 38 - 3; bool ruim = modo == "erro";
        Cx(g, 22, 26, 276, 84, 8, M(A, .1), M(A, .65), 2.4); foreach (int x in new[] { 22, 298 }) Bola(g, x, 62, 5, Tema.Cartao);
        for (int c = 0; c < 8; c++) {
            Cx(g, 34 + c * 32, 38, 27, 52, 3.5, M(A, .16), B, 1.3);
            for (int cx = 0; cx < 4; cx++) for (int cy = 0; cy < 8; cy++) {
                double d = frente - (c * 4 + cx) - (cy % 3) * .5; Color antes = confere ? A : V, depois = confere ? V : A; double brilho = d > 0 ? Math.Max(.62, 1 - d * .12) : u < 1 && t < 1.5 ? .12 : .5;
                Color cor = M(d > 0 ? depois : antes, brilho * (.8 + .2 * Sorte(c * 40 + cx * 9 + cy))); if (ruim && c == 5 && cx == 2 && cy == 3) cor = M(R, .55 + .45 * Onda(t * 1.6));
                Cx(g, 37.4 + c * 32 + cx * 5.3, 41.5 + cy * 5.8, 4.2, 4.6, 1, cor, Color.Empty, 0); } }
        double lx = 34 + Lim((frente + .5) / 32) * 251; if (frente > -1 && frente < 33) L(g, Op(confere ? V : A, .9), 2.4, lx, 20, lx, 98);
        for (int i = 0; i < 36; i++) if (i != 15) L(g, M(O, .55 + .45 * Perto(Vai(t, 1.5, 0), i / 36.0, .1)), 3.2, 29 + i * 7.5, 114, 29 + i * 7.5, 122);
        if (ruim) Anel(g, 34 + 5 * 32 + 14.5, 60.5, 12 + 3 * Onda(t * 1.6), R, 2.4);
    }

    static double Coracao(double x) { return x < 0 || x > 1 ? 0 : x < .16 ? 0 : x < .26 ? 6 * Math.Sin((x - .16) / .1 * Math.PI) : x < .36 ? 0 : x < .42 ? -(x - .36) / .06 * 9 : x < .5 ? -9 + (x - .42) / .08 * 56 : x < .58 ? 47 - (x - .5) / .08 * 66 : x < .64 ? -19 + (x - .58) / .06 * 19 : x < .76 ? 0 : x < .92 ? 10 * Math.Sin((x - .76) / .16 * Math.PI) : 0; }
    static void Saude(Graphics g, double t) {
        const double x0 = 104, w = 200, bat = 66.7; double u = Vai(t, 3, 0), ponta = u * w, fase = (ponta % bat) / bat, bate = Math.Exp(-Math.Pow((fase - .56) / .09, 2)) + .4 * Math.Exp(-Math.Pow((fase - .8) / .08, 2));
        for (int i = 0; i < 11; i++) L(g, Op(B, .45), 1, x0 + i * 20, 20, x0 + i * 20, 130); for (int i = 0; i < 6; i++) L(g, Op(B, .45), 1, x0, 20 + i * 22, x0 + w, 20 + i * 22);
        double px = 0, py = 0; for (int i = 0; i <= 200; i += 2) { double y = 84 - Coracao((i % bat) / bat), atras = ponta - i; if (atras < 0) atras += w; double a = 1 - atras / (w * .93); if (i > 0 && a > 0 && Math.Abs(i - 2 - ponta) > 2) L(g, Op(V, a), 2.8, px, py, x0 + i, y); px = x0 + i; py = y; }
        double yy = 84 - Coracao(fase); Bola(g, x0 + ponta, yy, 8, Op(V, .25)); Bola(g, x0 + ponta, yy, 3.8, V);
        for (int k = 0; k < 2; k++) Girado(g, 52, 76, 0, (1 + .16 * bate) * (k == 0 ? 1.18 + .15 * bate : 1), delegate { using (var p = new GraphicsPath()) { p.AddBezier(0, 27, -42, -2, -28, -34, 0, -14); p.AddBezier(0, -14, 28, -34, 42, -2, 0, 27); p.CloseFigure(); using (var b = new SolidBrush(k == 0 ? Op(R, .1 + .12 * bate) : M(R, .78 + .22 * bate))) g.FillPath(b, p); } });
        Arco(g, 41, 66, 8, 190, 70, Op(Color.White, .55), 2.6);
    }

    // As peças passam na esteira, a lupa confere e cada uma sai com o visto.
    static void Esteira(Graphics g, double t) {
        double u = Vai(t, 1.9, 0), anda = Macio(u / .55), foco = u > .55 ? Math.Sin((u - .55) / .45 * Math.PI) : 0; int base0 = (int)Math.Floor(t / 1.9);
        Cx(g, 12, 106, 296, 18, 9, M(A, .07), B, 2); for (int i = 0; i < 11; i++) { double cx = 24 + i * 27.2; Anel(g, cx, 115, 5.4, S, 1.6); double a = (base0 + anda) * 5.2; L(g, S, 1.4, cx - 4 * Math.Cos(a), 115 - 4 * Math.Sin(a), cx + 4 * Math.Cos(a), 115 + 4 * Math.Sin(a)); }
        for (int i = -1; i < 6; i++) {
            double x = -32 + (i + anda) * 64; if (x < -20 || x > 340) continue; int id = ((i - base0) % 4 + 4) % 4; double some = Math.Min(1, Math.Min((x + 6) / 26, (326 - x) / 26)); if (some <= 0.02) continue; double q = 34 * Macio(some), y = 104;
            if (id == 0) Processador(g, x - q * .42, y - q * .98, q * .84, .7, t);
            else if (id == 1) { Cx(g, x - q * .62, y - q * .72, q * 1.24, q * .6, 4, M(A, .14), M(A, .75), 1.8); foreach (int k in new[] { -1, 1 }) Ventoinha(g, x + k * q * .3, y - q * .42, q * .23, t * 330, A); L(g, S, 2, x - q * .4, y - 3, x + q * .1, y - 3); }
            else if (id == 2) { Cx(g, x - q * .46, y - q, q * .92, q * .92, 5, M(A, .14), M(A, .75), 1.8); Forma(g, M(A, .9), x - q * .28, y - q * .62, x - q * .14, y - q * .62, x + q * .04, y - q * .8, x + q * .04, y - q * .28, x - q * .14, y - q * .46, x - q * .28, y - q * .46); for (int k = 0; k < 2; k++) Arco(g, x + q * .04, y - q * .54, q * (.16 + .13 * k), -48, 96, M(A, .35 + .65 * Onda(Vai(t, 1, -k * .3))), 2); }
            else { Cx(g, x - q * .46, y - q, q * .92, q * .92, 5, M(A, .14), M(A, .75), 1.8); Cx(g, x - q * .24, y - q * .76, q * .48, q * .4, 2, Color.Empty, M(A, .9), 2); for (int k = 0; k < 3; k++) L(g, M(A, .9), 2, x - q * .14 + k * q * .14, y - q * .7, x - q * .14 + k * q * .14, y - q * .6); L(g, M(A, .9), 2.4, x, y - q * .36, x, y - q * .18); }
            double feito = x > 161 ? 1 : Math.Abs(x - 160) < 1.5 ? (u - .72) / .16 : 0; Certo(g, x + q * .5, y - q * 1.02, 8.5 * Math.Min(1, some * 1.4), feito);
        }
        Lupa(g, 156, 78 - 5 * foco, 25 + 3 * foco);
    }

    // A vassoura junta a poeira e joga na lixeira.
    static void Vassoura(Graphics g, double t) {
        double u = Vai(t, 3, 0), ida = Macio(u / .56), volta = Macio((u - .7) / .28), bx = 40 + 158 * (ida - volta), chao = 124, balanco = u < .56 ? 13 * Math.Sin(u * 34) : u < .7 ? 24 * Macio((u - .56) / .05) * (1 - Macio((u - .62) / .08)) : 0; double abre = Perto(u, .72, .13);
        L(g, B, 2.4, 14, chao + 2, 306, chao + 2);
        Girado(g, 298, 72, 34 * abre, 1, delegate { Cx(g, -48, -7, 50, 7, 3, M(A, .3), A, 2); Arco(g, -23, -7, 6, 180, 180, A, 2.2); });
        Forma(g, M(A, .14), 254, 76, 294, 76, 290, 124, 258, 124); L(g, A, 2.4, 254, 76, 258, 124, 290, 124, 294, 76, 254, 76); for (int i = 0; i < 3; i++) L(g, M(A, .6), 2, 266 + i * 8, 86, 266.6 + i * 7.4, 115);
        for (int i = 0; i < 15; i++) {
            double x = 66 + i * 9 + 5 * Sorte(i), y = chao - 2.4 - 7 * Sorte(i + 20) * Macio((bx + 14 - x) / 40), r = 1.8 + 2.4 * Sorte(i + 60), a = Macio(u / .1), v = (u - .57 - i * .009) / .15; Color c = i % 4 == 0 ? O : i % 4 == 2 ? A : S;
            if (u < .57 + i * .009) { double empurra = bx + 16 + 14 * Sorte(i + 7); if (empurra > x) { x = empurra; y -= 6 * Math.Abs(Math.Sin(t * 9 + i)); } }
            else { v = Lim(v); double de = 214 + 14 * Sorte(i + 7); x = de + (274 - de) * v; y = chao - 4 - 74 * Math.Sin(v * Math.PI * .72); if (v >= 1) a = 0; }
            if (a > 0) { if (i % 3 == 0) Cx(g, x - r, y - r, r * 2, r * 2, .8, Op(c, a), Color.Empty, 0); else Bola(g, x, y, r, Op(c, a)); } }
        Girado(g, bx, chao, balanco, 1, delegate {
            L(g, O, 4.6, 0, -34, -26, -112); Forma(g, M(A, .85), -11, -36, 9, -40, 13, -28, -10, -24);
            for (int i = 0; i < 7; i++) L(g, M(O, .8), 3, -8 + i * 3.2, -26 - i * .4, -13 + i * 5.4 + (u < .56 ? -3 * Math.Cos(u * 34) : 0), -1.5); });
        for (int i = 0; i < 4; i++) { double b = Onda(Lim((u - .74 - i * .035) / .2)), sx = 82 + i * 38, sy = chao - 16 - 13 * (i % 2), q = 6 * b; if (b > .03) Forma(g, Op(V, b), sx, sy - q, sx + q * .25, sy - q * .25, sx + q, sy, sx + q * .25, sy + q * .25, sx, sy + q, sx - q * .25, sy + q * .25, sx - q, sy, sx - q * .25, sy - q * .25); }
    }

    // O disco gira e cada pasta vai mostrando o tamanho.
    static void Disco(Graphics g, double t) {
        Cx(g, 14, 6, 140, 138, 10, M(A, .05), B, 2); Prato(g, 78, 70, 54, t); double u = Vai(t, 4.6, 0);
        for (int i = 0; i < 4; i++) {
            double y = 14 + i * 34, cheio = new[] { 1, .74, .5, .3 }[i], k = Macio((u - .08 - i * .13) / .28) * (1 - Macio((u - .9) / .1)), lendo = k > 0 && k < 1 && u < .9 ? 1 : 0;
            Forma(g, M(O, .8), 176, y + 1, 184, y + 1, 187, y + 4, 197, y + 4, 197, y + 18, 176, y + 18); Cx(g, 176, y + 6, 21, 13, 2, O, Color.Empty, 0);
            Cx(g, 206, y + 5, 100, 11, 5.5, M(A, .1), Color.Empty, 0); if (k > .02) Cx(g, 206, y + 5, Math.Max(11, 100 * cheio * k), 11, 5.5, M(A, i == 0 ? 1 : .85 - i * .14), Color.Empty, 0); if (lendo > 0) Bola(g, 206 + Math.Max(11, 100 * cheio * k) - 5.5, y + 10.5, 7.5, Op(A, .35)); }
    }

    // Os programas saem do caminho e o controle acende. Modo abrir: eles voltam.
    static void Controle(Graphics g, double t, string modo) {
        double[] wx = { 42, 278, 36, 284 }, wy = { 30, 28, 112, 114 }; int aperta = (int)(t * 2.6) % 4;
        for (int i = 0; i < 4; i++) {
            double u = Vai(t, 3.6, -i * .25), k = modo == "abrir" ? 1 - u : u, some = Macio((k - .3) / .4), nasce = Macio(k < .3 ? 1 : (k - .86) / .14), x, y, q; if (modo == "procurar") { some = 0; nasce = .75 + .25 * Onda(u); }
            if (some < 1) { x = wx[i] + (160 - wx[i]) * some; y = wy[i] + (82 - wy[i]) * some; q = 1 - some; } else { x = wx[i]; y = wy[i]; q = nasce; } if (q < .04) continue;
            Girado(g, x, y, some < 1 ? some * 70 * (i % 2 == 0 ? 1 : -1) : 0, q, delegate { Cx(g, -25, -17, 50, 34, 5, M(A, .09), M(A, .7), 2); L(g, M(A, .7), 1.8, -24, -7, 24, -7); for (int j = 0; j < 3; j++) Bola(g, -18 + j * 6, -12, 1.8, j == 0 ? R : j == 1 ? O : V); L(g, B, 2.4, -16, 1, 13, 1); L(g, B, 2.4, -16, 8, 4, 8); }); }
        double pulo = 1.5 * Math.Sin(t * 5.2);
        Girado(g, 160, 82 + pulo, 2.2 * Math.Sin(t * 2.6), 1, delegate {
            using (var p = new GraphicsPath()) { p.AddBezier(-38, -27, -62, -30, -74, 10, -70, 28); p.AddBezier(-70, 28, -66, 44, -48, 38, -34, 17); p.AddLine(-34, 17, 34, 17); p.AddBezier(34, 17, 48, 38, 66, 44, 70, 28); p.AddBezier(70, 28, 74, 10, 62, -30, 38, -27); p.CloseFigure(); using (var b = new SolidBrush(Tema.Cartao)) g.FillPath(b, p); using (var b = new SolidBrush(M(A, .18))) g.FillPath(b, p); using (var n = new Pen(A, 2.6f)) g.DrawPath(n, p); }
            Cx(g, -50, -10, 24, 8, 2, M(A, .75), Color.Empty, 0); Cx(g, -42, -18, 8, 24, 2, M(A, .75), Color.Empty, 0);
            double[] bx = { 38, 49, 38, 27 }, by = { -17, -6, 5, -6 }; Color[] cs = { V, R, A, O }; for (int i = 0; i < 4; i++) { bool on = i == aperta; if (on) Bola(g, bx[i], by[i], 8, Op(cs[i], .3)); Bola(g, bx[i], by[i], 5, on ? cs[i] : M(cs[i], .5)); }
            foreach (int k in new[] { -1, 1 }) { Bola(g, k * 17, 8, 9, M(A, .3)); Bola(g, k * 17 + 3 * Math.Cos(t * 3.1 * k), 8 + 3 * Math.Sin(t * 3.1), 6, A); } Cx(g, -7, -17, 14, 6, 3, M(A, .4 + .6 * Onda(t * .8)), Color.Empty, 0); });
    }

    static void Engrenagem(Graphics g, double x, double y, double r, int dentes, double graus, Color c) {
        Girado(g, x, y, graus, 1, delegate { var p = new double[dentes * 8]; for (int i = 0; i < dentes; i++) { double passo = 2 * Math.PI / dentes, a = i * passo; double[] da = { -.27, -.15, .15, .27 }, dr = { r, r + 9, r + 9, r }; for (int k = 0; k < 4; k++) { p[i * 8 + k * 2] = Math.Cos(a + da[k] * passo) * dr[k]; p[i * 8 + k * 2 + 1] = Math.Sin(a + da[k] * passo) * dr[k]; } }
            Forma(g, M(c, .35), p); Bola(g, 0, 0, r * .93, M(c, .35)); Anel(g, 0, 0, r * .72, M(c, .8), 2.2); Bola(g, 0, 0, r * .52, Tema.Cartao); });
    }
    static void Ajustes(Graphics g, double t) {
        Engrenagem(g, 88, 84, 40, 12, t * 40, A); Engrenagem(g, 151, 53, 21, 6, -t * 80 + 6, O);
        double b = .8 + .2 * Onda(t * 1.2); Forma(g, M(O, b), 93, 64, 76, 88, 87, 88, 82, 105, 100, 80, 89, 80);
        for (int i = 0; i < 3; i++) { double y = 42 + i * 34, k = .5 + .38 * Math.Sin(t * (.9 + .27 * i) + i * 2.1), x = 200 + 104 * k; Cx(g, 200, y - 3, 104, 6, 3, M(A, .16), Color.Empty, 0); Cx(g, 200, y - 3, Math.Max(6, 104 * k), 6, 3, new[] { A, V, O }[i], Color.Empty, 0); Bola(g, x, y, 9, Tema.Cartao); Anel(g, x, y, 8, new[] { A, V, O }[i], 3); }
    }

    // Os programas giram em volta do botão de ligar e acendem quando passam na frente.
    static void Partida(Graphics g, double t) {
        Action<bool> roda = frente => { for (int i = 0; i < 7; i++) { double a = t * .95 + i * 2 * Math.PI / 7, s = Math.Sin(a); if (s > 0 != frente) continue; double z = .62 + .38 * (s + 1) / 2, x = 160 + 118 * Math.Cos(a), y = 76 + 40 * s, luz = Perto(Vai(a / (2 * Math.PI), 1, 0), .25, .13); Color c = new[] { A, V, O, R }[i % 4];
            Girado(g, x, y, 0, z * (1 + .22 * luz), delegate { Cx(g, -14, -14, 28, 28, 7, M(c, .14 + .3 * luz), M(c, .5 + .5 * luz), 2.2); if (i % 3 == 0) Bola(g, 0, 0, 6, M(c, .6 + .4 * luz)); else if (i % 3 == 1) Cx(g, -6, -6, 12, 12, 2.5, M(c, .6 + .4 * luz), Color.Empty, 0); else Forma(g, M(c, .6 + .4 * luz), -4.5, -7, 7.5, 0, -4.5, 7); }); } };
        using (var n = new Pen(B, 1.6f) { DashStyle = DashStyle.Dot }) g.DrawEllipse(n, 42, 36, 236, 80);
        roda(false); Bola(g, 160, 72, 37, Tema.Cartao); Bola(g, 160, 72, 37, Op(A, .1 + .1 * Onda(t * .6))); Arco(g, 160, 72, 37, t * 190, 90 + 60 * Math.Sin(t * 1.7), A, 3.4);
        Arco(g, 160, 74, 17, -52, 284, A, 5); L(g, A, 5, 160, 50, 160, 70); roda(true);
    }

    // Os aplicativos em fila: uma luz passa, e alguns saem. Modo remover: saem mais.
    static void Caixas(Graphics g, double t, string modo) {
        double u = Vai(t, 3.4, 0);
        for (int i = 0; i < 18; i++) {
            int c = i % 6, l = i / 6; double x = 60 + c * 40, y = 31 + l * 44, luz = Perto(u, .1 + (c + l) * .1, .1); bool sai = modo == "remover" ? i % 3 == 1 : i == 3 || i == 7 || i == 16; double k = sai ? Macio((u - .22 - (c + l) * .06) / .16) * (1 - Macio((u - .88) / .1)) : 0; Color cor = new[] { A, V, O, A, R, A }[(i * 5 + l) % 6];
            if (k > .01) Cx(g, x - 15, y - 15, 30, 30, 8, Color.Empty, Op(B, k), 1.6);
            if (k < .98) Girado(g, x, y - 26 * k, 50 * k, (1 - k) * (1 + .1 * luz), delegate { Cx(g, -15, -15, 30, 30, 8, M(cor, .16 + .3 * luz), M(cor, .45 + .55 * luz), 1.8); Color d = M(cor, .6 + .4 * luz); if (i % 4 == 0) Bola(g, 0, 0, 6, d); else if (i % 4 == 1) Forma(g, d, -5, -7, 8, 0, -5, 7); else if (i % 4 == 2) { L(g, d, 2.6, -7, -4, 7, -4); L(g, d, 2.6, -7, 4, 3, 4); } else Anel(g, 0, 0, 5.4, d, 3); }); }
    }

    // Um tique por segundo, para a animação não pesar na própria medição.
    static void Cronometro(Graphics g, double t, double feito) {
        double s = Math.Floor(t), k = feito >= 0 ? feito : (s % 10) / 10;
        Cx(g, 152, 8, 16, 12, 3, A, Color.Empty, 0); Girado(g, 160, 82, 38, 1, delegate { Cx(g, -5, -66, 10, 9, 2, M(A, .8), Color.Empty, 0); });
        Bola(g, 160, 82, 56, M(A, .09)); if (k > 0) using (var b = new SolidBrush(M(A, .28))) g.FillPie(b, 112, 34, 96, 96, -90, (float)(360 * Lim(k))); Anel(g, 160, 82, 56, A, 4);
        for (int i = 0; i < 10; i++) { double a = (i * 36 - 90) * Math.PI / 180; bool foi = i / 10.0 <= k; L(g, foi ? A : S, foi ? 3.4 : 2.2, 160 + 43 * Math.Cos(a), 82 + 43 * Math.Sin(a), 160 + 49 * Math.Cos(a), 82 + 49 * Math.Sin(a)); }
        double p = (k * 360 - 90) * Math.PI / 180; L(g, O, 3.6, 160 - 9 * Math.Cos(p), 82 - 9 * Math.Sin(p), 160 + 38 * Math.Cos(p), 82 + 38 * Math.Sin(p)); Bola(g, 160, 82, 6, O);
    }

    static void Volta(Graphics g, double t) {
        double giro = -t * 95; Bola(g, 160, 75, 42, M(A, .1)); Anel(g, 160, 75, 42, M(A, .7), 2.6); for (int i = 0; i < 12; i++) { double a = i * Math.PI / 6; L(g, S, i % 3 == 0 ? 3 : 1.6, 160 + 33 * Math.Cos(a), 75 + 33 * Math.Sin(a), 160 + 37 * Math.Cos(a), 75 + 37 * Math.Sin(a)); }
        double m = -t * 4.2, h = -t * .8; L(g, A, 3.4, 160, 75, 160 + 27 * Math.Cos(m), 75 + 27 * Math.Sin(m)); L(g, O, 4.4, 160, 75, 160 + 17 * Math.Cos(h), 75 + 17 * Math.Sin(h)); Bola(g, 160, 75, 4.4, Tema.Texto);
        foreach (int k in new[] { 0, 180 }) { Arco(g, 160, 75, 60, giro + k, 128, V, 4.6); double a = (giro + k) * Math.PI / 180, x = 160 + 60 * Math.Cos(a), y = 75 + 60 * Math.Sin(a); Girado(g, x, y, giro + k, 1, delegate { Forma(g, V, -10, 2, 10, 2, 0, -13); }); }
    }

    static void Baixar(Graphics g, double t) {
        for (int i = 0; i < 2; i++) { double u = Vai(t, 1.3, i * .5), a = Math.Min(1, 5 * Math.Min(u, 1 - u)), y = 2 + 86 * u; Forma(g, Op(A, a), 152, y, 168, y, 168, y + 17, 181, y + 17, 160, y + 37, 139, y + 17, 152, y + 17); }
        double b = Perto(Vai(t, .65, 0), .95, .3); L(g, M(A, .6 + .4 * b), 8, 104, 104 + 2 * b, 104, 132 + 2 * b, 216, 132 + 2 * b, 216, 104 + 2 * b);
    }

    // Uma peça do PC, com o centro em 0,0: 0 processador, 1 memória, 2 placa de vídeo, 3 disco. A nova é maior e acesa.
    static void Peca(Graphics g, int i, bool nova, double t, double luz) {
        Color c = nova ? A : S, fundo = M(c, .14 + .22 * luz), chip = M(c, nova ? .5 + .5 * luz : .55);
        if (i == 0) {
            double q = nova ? 30 : 24, m = q / 2, n = q * .42; for (int k = 0; k < 3; k++) { double d = -m + q * (.25 + .25 * k); L(g, c, 1.6, d, -m - 4, d, -m); L(g, c, 1.6, d, m, d, m + 4); L(g, c, 1.6, -m - 4, d, -m, d); L(g, c, 1.6, m, d, m + 4, d); }
            Cx(g, -m, -m, q, q, 4, fundo, c, 1.8); Cx(g, -n / 2, -n / 2, n, n, 2, chip, Color.Empty, 0);
        }
        else if (i == 1) for (int k = 0; k < (nova ? 2 : 1); k++) { double x = nova ? -9 + k * 11 : -9; Cx(g, x, -19, 7, 38, 1.6, fundo, c, 1.5); for (int j = 0; j < 3; j++) Cx(g, x + 1.8, -15 + j * 11, 3.4, 8, .8, chip, Color.Empty, 0); }
        else if (i == 2) {
            double w = nova ? 90 : 56, h = nova ? 25 : 18; Cx(g, -45, -h / 2, w, h, 4, fundo, c, 1.8);
            if (nova) for (int k = 0; k < 3; k++) Ventoinha(g, -30 + k * 30, 0, 9.6, t * 330 + k * 40, c); else { Ventoinha(g, -31, 0, 6.4, t * 70, c); L(g, c, 1.6, -18, -3, 4, -3); L(g, c, 1.6, -18, 3, 4, 3); }
        }
        else if (nova) { Cx(g, -21, -6, 42, 12, 2.4, fundo, c, 1.7); for (int k = 0; k < 3; k++) Cx(g, -16 + k * 11, -3, 8, 6, 1, chip, Color.Empty, 0); }
        else { Cx(g, -14, -10, 28, 20, 3, fundo, c, 1.7); Anel(g, -3, 0, 6.4, c, 1.5); Bola(g, -3, 0, 1.6, c); L(g, c, 1.6, 9, 6, 1, 1); }
    }

    // Gabinete aberto: a peça velha sai, a nova entra, o desempenho sobe um degrau. No fim, o PC inteiro acende.
    public const double PassoUpgrade = .7, FimUpgrade = .95;
    static void Upgrade(Graphics g, double t) {
        double v = Vai(t, 4 * PassoUpgrade + FimUpgrade, 0) * (4 * PassoUpgrade + FimUpgrade) / PassoUpgrade; int qual = (int)Math.Min(4, v); double f = v - qual, e = qual == 4 ? f * PassoUpgrade / FimUpgrade : 0, volta = Macio((e - .84) / .16);
        double nivel = (qual + (qual < 4 ? Macio((f - .7) / .3) : 0)) * (1 - volta), festa = Macio(e / .2) * (1 - volta); Color caixa = Tema.Mistura(A, S, nivel / 4);
        double[] sx = { 130, 177, 151, 180 }, sy = { 39, 40, 83, 120 };
        // gabinete, placa-mãe, fonte e ventoinhas da frente
        if (festa > 0) for (int i = 3; i > 0; i--) Cx(g, 92 - i * 3, 4 - i * 2, 136 + i * 6, 136 + i * 4, 10 + i * 2, Color.Empty, Op(A, festa * (.3 - .07 * i) * (.6 + .4 * Onda(t * 1.4))), 3);
        L(g, caixa, 5, 108, 144, 122, 144); L(g, caixa, 5, 198, 144, 212, 144); Cx(g, 92, 4, 136, 137, 9, M(caixa, .07), caixa, 2.4);
        Cx(g, 100, 12, 104, 90, 5, M(A, .05 + .05 * nivel / 4), B, 1.5); L(g, B, 1.6, 97, 107, 223, 107); Cx(g, 100, 111, 46, 23, 3, M(S, .12), S, 1.5); Anel(g, 114, 122.5, 7, S, 1.4); L(g, O, 1.8, 146, 117, 155, 117);
        for (int i = 0; i < 3; i++) Ventoinha(g, 215, 24 + i * 29, 8.4, t * (90 + 90 * nivel) + i * 35, Tema.Mistura(A, S, nivel / 4));
        foreach (var p in new[] { new double[] { 150, 35, 164, 35 }, new double[] { 150, 42, 164, 42 }, new double[] { 124, 60, 124, 68 }, new double[] { 134, 60, 134, 68 } }) L(g, M(A, .2 + .6 * nivel / 4 * Onda(t * 1.3 + p[0])), 1.5, p);
        for (int i = 0; i < 4; i++) { int n = i; double pulo = 1 + .07 * festa * Math.Sin(t * 9 + i * 1.4);
            if (i > qual) Girado(g, sx[i], sy[i], 0, 1, delegate { Peca(g, n, false, t, 0); });
            else if (i < qual && volta < .5) Girado(g, sx[i], sy[i], 0, pulo * (1 - 2 * volta), delegate { Peca(g, n, true, t, Math.Max(festa, .5 * Onda(t * .9 + n * .25))); });
            else if (i < qual) Girado(g, sx[i], sy[i], 0, 2 * volta - 1, delegate { Peca(g, n, false, t, 0); }); }
        // degraus do desempenho
        for (int i = 0; i < 5; i++) { double h = 16 + i * 15, a = i == 0 ? 1 : Lim(nivel - i + 1), x = 246 + i * 13.4; Cx(g, x, 138 - h, 9.6, h, 2.4, M(S, .14), Color.Empty, 0); if (a > .03) Cx(g, x, 138 - h * a, 9.6, h * a, 2.4, i == 0 ? S : Tema.Mistura(V, A, i / 4.0), Color.Empty, 0); }
        if (festa > 0) { double y = 40 - 5 * Math.Abs(Math.Sin(t * 5)); Forma(g, Op(V, festa), 304, y - 18, 315, y - 5, 308, y - 5, 308, y + 9, 300, y + 9, 300, y - 5, 293, y - 5); Certo(g, 228, 7, 12, festa); }
        if (qual == 4) return;
        // a troca da vez
        double sai = Macio(f / .42), vem = Macio((f - .24) / .5), px = sx[qual], py = sy[qual];
        if (sai < 1) Girado(g, px + (34 - px) * sai, py + (112 - py) * sai - 26 * Math.Sin(sai * Math.PI), -70 * sai, 1 - .8 * Macio((sai - .45) / .55), delegate { Peca(g, qual, false, t, 0); });
        if (vem > 0) {
            Func<double, double> ex = k => 292 + (px - 292) * k, ey = k => 24 + (py - 24) * k - 10 * Math.Sin(k * Math.PI);
            if (vem < 1) for (int i = 1; i < 6; i++) { double k = Math.Max(0, vem - i * .06); Bola(g, ex(k), ey(k), 5 - i * .7, Op(A, .34 - i * .05)); }
            Girado(g, ex(vem), ey(vem), 24 * (1 - vem), (.5 + .5 * vem) * (1 + .12 * Math.Sin(Lim((f - .74) / .26) * Math.PI)), delegate { Peca(g, qual, true, t, 1); });
        }
        double onda = Lim((f - .72) / .28); if (onda > 0 && onda < 1) { double r = (qual == 2 ? 30 : 16) + 20 * onda; Anel(g, px, py, r, Op(V, .9 * (1 - onda)), 2.4); for (int i = 0; i < 8; i++) { double a = i * Math.PI / 4 + .4; L(g, Op(O, 1 - onda), 2, px + (r - 3) * Math.Cos(a), py + (r - 3) * Math.Sin(a), px + (r + 4) * Math.Cos(a), py + (r + 4) * Math.Sin(a)); } }
    }

    public static readonly string[] Todas = { "upgrade", "rede", "pecas", "memoria", "saude", "drivers", "limpeza", "disco", "jogo", "ajustes", "partida", "apps", "medir", "voltar", "baixar" };
    public static void Desenhar(Graphics g, string tipo, RectangleF onde, double t, string modo, double feito) {
        var s = g.Save(); float k = Math.Min(onde.Width / 320f, onde.Height / 150f);
        try {
            g.SmoothingMode = SmoothingMode.AntiAlias; g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.TranslateTransform(onde.X + (onde.Width - 320 * k) / 2, onde.Y + (onde.Height - 150 * k) / 2); g.ScaleTransform(k, k);
            switch (tipo) {
                case "rede": Rede(g, t, modo); break; case "pecas": Pecas(g, t); break; case "memoria": Memoria(g, t, modo); break; case "saude": Saude(g, t); break; case "drivers": Esteira(g, t); break;
                case "limpeza": Vassoura(g, t); break; case "disco": Disco(g, t); break; case "jogo": Controle(g, t, modo); break; case "ajustes": Ajustes(g, t); break; case "partida": Partida(g, t); break;
                case "apps": Caixas(g, t, modo); break; case "medir": Cronometro(g, t, feito); break; case "voltar": Volta(g, t); break; case "baixar": Baixar(g, t); break; case "upgrade": Upgrade(g, t); break;
            }
        }
        finally { g.Restore(s); }
    }
}

// A cena toma conta da tela: cobre cartões e tabela enquanto o trabalho roda e, no fim, sai e deixa o resultado.
public class Cena : Control {
    public string Tipo = "", Titulo = "", Texto = "", Modo = ""; public bool Ativa, Solta;   // Solta: só o desenho, sem texto, no lugar em que foi posta
    double feito = -1; public double Feito { get { return feito; } set { if (Math.Abs(value - feito) < .004) return; feito = value; Invalidate(); } }
    double inicio, ultimo = -1; bool naTela; readonly Timer espera = new Timer(), saida = new Timer(); Control alvo;
    // O que a cena cobre. Fica por cima, sempre do mesmo tamanho.
    public Control Alvo { get { return alvo; } set { alvo = value; alvo.Parent.Controls.Add(this); alvo.SizeChanged += Seguir; alvo.LocationChanged += Seguir; } }
    void Seguir(object s, EventArgs e) { if (naTela) Bounds = alvo.Bounds; }
    public Cena() {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); BackColor = Tema.Cartao; Visible = false; TabStop = false; AccessibleRole = AccessibleRole.Animation;
        espera.Interval = 250; espera.Tick += delegate { espera.Stop(); if (Ativa) Aparecer(); }; saida.Tick += delegate { Sumir(); };
    }
    public double Tempo { get { return Math.Max(0, Ritmo.Agora - inicio); } }
    // Com resultado na tela, espera um instante: trabalho rápido não chega a cobrir nada.
    public void Mostrar(string tipo, string titulo, string texto, string modo, bool jaTemResultado) {
        bool nova = !Ativa || Tipo != tipo; Tipo = tipo; Modo = modo; Feito = -1; Dizer(titulo, texto); saida.Stop();
        if (!nova) { Invalidate(); return; }
        Ativa = true; if (naTela) { Invalidate(); return; }
        if (jaTemResultado) espera.Start(); else Aparecer();
    }
    public void Dizer(string titulo, string texto) { if (titulo == Titulo && texto == Texto) return; Titulo = titulo; Texto = texto; AccessibleName = titulo + ". " + texto; Invalidate(); }
    void Aparecer() {
        if (Parent == null) return; espera.Stop(); inicio = Ritmo.Agora; ultimo = -1; naTela = true;
        if (alvo != null) { Bounds = alvo.Bounds; BringToFront(); }
        Visible = true; Ritmo.Entrar(this); Invalidate();
    }
    // Quem já apareceu fica pelo menos 0,8 s, para não piscar.
    public void Parar() {
        if (!Ativa) return; Ativa = false; espera.Stop(); if (!naTela) return;
        int falta = Ritmo.Parado ? 0 : (int)(800 - Tempo * 1000); if (falta < 15) Sumir(); else { saida.Interval = falta; saida.Start(); }
    }
    void Sumir() { saida.Stop(); if (Ativa) return; naTela = false; Ritmo.Sair(this); Visible = false; }
    public void Bater(bool anda) {
        double seg = Math.Floor(Tempo);
        if (!anda || Tipo == "medir") { if (seg == ultimo) return; ultimo = seg; if (!anda && Tipo != "medir" && Feito < 0) return; }
        Ritmo.Quadros++; Invalidate(Area());
    }
    Rectangle Area() {
        if (Solta) return ClientRectangle;
        int h = Math.Max(0, Math.Min(Height - Tema.Px(130), Tema.Px(300))), w = Math.Min(Width - Tema.Px(30), h * 320 / 150); h = Math.Min(h, w * 150 / 320);
        return new Rectangle((Width - w) / 2, Math.Max(Tema.Px(8), (Height - h - Tema.Px(100)) / 2), w, h);
    }
    protected override void Dispose(bool d) { if (d) { Ritmo.Sair(this); espera.Dispose(); saida.Dispose(); } base.Dispose(d); }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics; if (Width < 20 || Height < 20) return; var a = Area();
        if (Solta) { g.Clear(Parent.BackColor); Cenas.Desenhar(g, Tipo, a, Tempo, Modo, -1); return; }
        if (a.Contains(e.ClipRectangle)) g.Clear(Tema.Cartao); else { g.Clear(Tema.Fundo); Tema.Caixa(g, new RectangleF(.5f, .5f, Width - 1.5f, Height - 1.5f), Tema.Px(8), Tema.Cartao, Tema.Borda); }
        if (a.Height > Tema.Px(40)) Cenas.Desenhar(g, Tipo, a, Tempo, Modo, Tipo == "medir" ? Math.Min(1, Math.Floor(Tempo) / 10) : Feito);
        var f = TextFormatFlags.NoPrefix | TextFormatFlags.WordBreak | TextFormatFlags.EndEllipsis | TextFormatFlags.HorizontalCenter; int y = a.Bottom + Tema.Px(12), w = Math.Min(Width - Tema.Px(30), Tema.Px(620)), x = (Width - w) / 2;
        TextRenderer.DrawText(g, Titulo, Tema.Numero, new Rectangle(x, y, w, Tema.Px(28)), Tema.Texto, f); TextRenderer.DrawText(g, Texto, Tema.Normal, new Rectangle(x, y + Tema.Px(32), w, Tema.Px(22)), Tema.Suave, f);
        if (Feito >= 0) Tema.Barra(g, new RectangleF((Width - Tema.Px(300)) / 2f, y + Tema.Px(66), Tema.Px(300), Tema.Px(5)), Feito, Tema.Destaque);
    }
}
}
'@
