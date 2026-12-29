# Cartão com gráfico, usado pelo Monitor ao vivo. Entra no mesmo pacote de componentes de tema.ps1.

$script:CodigoVisual += @'

namespace CentralDoPC {
public class Grafico : Control {
    public string Rotulo = "", Valor = "...", Detalhe = "", Maximo = "", Situacao = "", Glifo = "", Unidade = "%"; public Color Cor = Color.Gray; public int Segundos = 60;
    const int Cabe = 3700;   // pouco mais de uma hora, uma leitura por segundo
    readonly DateTime[] horas = new DateTime[Cabe]; readonly float[] valores = new float[Cabe]; int fim, quantos, mouse = -1;
    public Grafico() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); }
    public int Pontos { get { return quantos; } }
    public void Somar(DateTime h, double v) { if (v < 0) return; horas[fim] = h; valores[fim] = (float)v; fim = (fim + 1) % Cabe; if (quantos < Cabe) quantos++; }
    public void Limpar() { fim = quantos = 0; Invalidate(); }
    protected override void OnMouseMove(MouseEventArgs e) { mouse = e.X; Invalidate(); base.OnMouseMove(e); }
    protected override void OnMouseLeave(EventArgs e) { mouse = -1; Invalidate(); base.OnMouseLeave(e); }
    static string Tempo(int s) { return s < 3600 ? "há " + s / 60 + " min" : "há " + s / 3600 + " h"; }

    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics; g.Clear(Parent.BackColor); int m = Tema.Px(16);
        Tema.Caixa(g, new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f), Tema.Px(9), Tema.Cartao, Tema.Borda);
        int q = Tema.Px(38); var ic = new Rectangle(m, m, q, q); TextFormatFlags f = TextFormatFlags.NoPrefix | TextFormatFlags.EndEllipsis | TextFormatFlags.NoPadding, medir = TextFormatFlags.NoPrefix | TextFormatFlags.NoPadding;   // medir com EndEllipsis devolveria o texto já cortado
        Tema.Caixa(g, ic, Tema.Px(9), Tema.Mistura(Tema.Destaque, Tema.Cartao, .16), Color.Empty);
        TextRenderer.DrawText(g, Glifo, Tema.IconeGrande, ic, Tema.Destaque, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
        int x = m + q + Tema.Px(12), pw = Situacao != "" ? Grade.Pilula(g, Situacao, Cor, Width - m, m + Tema.Px(9), true) : 0;
        TextRenderer.DrawText(g, Rotulo, Tema.Normal, new Rectangle(x, m - Tema.Px(1), Width - m - x - pw - Tema.Px(6), Tema.Px(18)), Tema.Suave, f);
        int mw = TextRenderer.MeasureText(g, Maximo, Tema.Pequena, Size.Empty, medir).Width;
        TextRenderer.DrawText(g, Valor, Tema.Numero, new Rectangle(x, m + Tema.Px(16), Width - m - x - mw - Tema.Px(8), Tema.Px(27)), Tema.Texto, f);
        TextRenderer.DrawText(g, Maximo, Tema.Pequena, new Rectangle(Width - m - mw, m + Tema.Px(24), mw, Tema.Px(17)), Tema.Suave, f);
        TextRenderer.DrawText(g, Detalhe, Tema.Pequena, new Rectangle(m, m + q + Tema.Px(9), Width - 2 * m, Tema.Px(17)), Tema.Suave, f);

        int topo = m + q + Tema.Px(36), base_ = Height - m - Tema.Px(16), esq = m + Tema.Px(30), dir = Width - m; int w = dir - esq, h = base_ - topo;
        if (w < 40 || h < 24) return;
        foreach (int marca in new int[] { 0, 50, 100 }) {
            int y = base_ - h * marca / 100;
            using (var c = new Pen(Tema.Borda)) g.DrawLine(c, esq, y, dir, y);
            TextRenderer.DrawText(g, marca.ToString(), Tema.Pequena, new Rectangle(m, y - Tema.Px(8), Tema.Px(24), Tema.Px(16)), Tema.Suave, f | TextFormatFlags.Right | TextFormatFlags.VerticalCenter);
        }
        TextRenderer.DrawText(g, Tempo(Segundos), Tema.Pequena, new Rectangle(esq, base_ + Tema.Px(3), w / 2, Tema.Px(16)), Tema.Suave, f);
        TextRenderer.DrawText(g, "agora", Tema.Pequena, new Rectangle(esq + w / 2, base_ + Tema.Px(3), w - w / 2, Tema.Px(16)), Tema.Suave, f | TextFormatFlags.Right);
        if (quantos == 0) return;

        // Uma coluna por pixel, guardando o maior valor: assim um pico curto não some no período de uma hora.
        var col = new float[w + 1]; var quando = new DateTime[w + 1]; for (int i = 0; i <= w; i++) col[i] = -1;
        var ultimo = horas[(fim - 1 + Cabe) % Cabe];
        for (int i = 1; i <= quantos; i++) {
            int p = (fim - i + Cabe) % Cabe; double atras = (ultimo - horas[p]).TotalSeconds; if (atras > Segundos || atras < 0) break;
            int c = w - (int)Math.Round(atras / Segundos * w);
            if (valores[p] > col[c]) { col[c] = valores[p]; quando[c] = horas[p]; }
        }
        int vao = (int)Math.Ceiling(5.0 / Segundos * w) + 1;   // mais de 5 segundos sem leitura (pausa): a linha se interrompe
        var trecho = new System.Collections.Generic.List<PointF>(); int antes = -1;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        for (int i = 0; i <= w; i++) {
            if (col[i] < 0) continue;
            if (antes >= 0 && i - antes > vao) { Trecho(g, trecho, base_); trecho.Clear(); }
            trecho.Add(new PointF(esq + i, base_ - h * Math.Min(100f, col[i]) / 100f)); antes = i;
        }
        Trecho(g, trecho, base_);
        if (mouse >= esq && mouse <= dir) {
            int alvo = mouse - esq, perto = -1; for (int i = 0; i <= w; i++) if (col[i] >= 0 && (perto < 0 || Math.Abs(i - alvo) < Math.Abs(perto - alvo))) perto = i;
            if (perto >= 0 && Math.Abs(perto - alvo) <= vao) {
                float py = base_ - h * Math.Min(100f, col[perto]) / 100f; int px = esq + perto, r = Tema.Px(4);
                using (var c = new Pen(Tema.Suave)) g.DrawLine(c, px, topo, px, base_);
                Tema.Caixa(g, new RectangleF(px - r, py - r, 2 * r, 2 * r), r, Cor, Tema.Cartao);
                string t = quando[perto].ToString("HH:mm:ss") + "   " + col[perto].ToString("0") + (Unidade == "%" ? "%" : " " + Unidade);
                var s = TextRenderer.MeasureText(g, t, Tema.Pequena, Size.Empty, medir); int cw = s.Width + Tema.Px(16), ch = s.Height + Tema.Px(8);
                var caixa = new Rectangle(Math.Max(esq, Math.Min(dir - cw, px + (px + cw + Tema.Px(10) > dir ? -cw - Tema.Px(10) : Tema.Px(10)))), topo, cw, ch);
                Tema.Caixa(g, caixa, Tema.Px(5), Tema.Fundo, Tema.Borda);
                TextRenderer.DrawText(g, t, Tema.Pequena, caixa, Tema.Texto, f | TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);
            }
        }
        g.SmoothingMode = SmoothingMode.Default;
    }
    void Trecho(Graphics g, System.Collections.Generic.List<PointF> p, int chao) {
        if (p.Count == 0) return;
        if (p.Count == 1) { using (var b = new SolidBrush(Cor)) g.FillEllipse(b, p[0].X - 1.5f, p[0].Y - 1.5f, 3, 3); return; }
        var area = new System.Collections.Generic.List<PointF>(p); area.Add(new PointF(p[p.Count - 1].X, chao)); area.Add(new PointF(p[0].X, chao));
        using (var b = new SolidBrush(Color.FromArgb(38, Cor))) g.FillPolygon(b, area.ToArray());
        using (var c = new Pen(Cor, Math.Max(1.6f, Tema.Escala * 1.6f))) { c.LineJoin = LineJoin.Round; g.DrawLines(c, p.ToArray()); }
    }
}

// Faixa com a situação geral das temperaturas e uma leitura por componente.
public class FaixaTemperatura : Control {
    public string Situacao = "Medindo..."; public Color Cor = Color.Gray; public string[] Nomes = new string[0], Valores = new string[0]; public Color[] Cores = new Color[0];
    bool sobre;
    protected override void Dispose(bool d) { if (d) Ritmo.Sair(this); base.Dispose(d); }
    public FaixaTemperatura() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); Cursor = Cursors.Hand; }
    protected override void OnMouseEnter(EventArgs e) { sobre = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { sobre = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics; g.Clear(Parent.BackColor); int m = Tema.Px(16), q = Tema.Px(38), meio = Height / 2;
        Tema.Caixa(g, new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f), Tema.Px(9), Tema.Cartao, sobre ? Tema.Destaque : Tema.Borda);
        var ic = new Rectangle(m, meio - q / 2, q, q); Tema.Caixa(g, ic, Tema.Px(9), Tema.Mistura(Tema.Destaque, Tema.Cartao, .16), Color.Empty);
        bool medindo = Situacao == "Medindo..."; if (medindo) { Ritmo.Entrar(this); Cenas.Mini(g, "termometro", new RectangleF(ic.X + ic.Width / 2f - 24f * ic.Height / 52f, ic.Y + ic.Height / 26f, 150f * ic.Height / 52f, ic.Height * 48f / 52f), Ritmo.Agora); } else Ritmo.Sair(this);
        if (!medindo) TextRenderer.DrawText(g, "\uE9CA", Tema.IconeGrande, ic, Tema.Destaque, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
        var f = TextFormatFlags.NoPrefix | TextFormatFlags.EndEllipsis | TextFormatFlags.NoPadding; int x = ic.Right + Tema.Px(12), topo = meio - Tema.Px(21);
        int geral = Math.Max(Tema.Px(150), Width / 4 - x);
        Par(g, "Temperatura geral", Situacao, Cor, x, geral, topo, f, false);
        x += geral + m; if (Nomes.Length == 0) return;
        int cada = (Width - m - x) / Nomes.Length;
        for (int i = 0; i < Nomes.Length; i++) Par(g, Nomes[i], Valores[i], Cores[i], x + i * cada, cada - Tema.Px(8), topo, f, true);
    }
    void Par(Graphics g, string nome, string valor, Color cor, int x, int w, int topo, TextFormatFlags f, bool ponto) {
        TextRenderer.DrawText(g, nome, Tema.Normal, new Rectangle(x, topo, w, Tema.Px(18)), Tema.Suave, f);
        int d = ponto ? Tema.Px(9) : 0; if (ponto) Tema.Caixa(g, new RectangleF(x, topo + Tema.Px(29), d, d), d / 2f, cor, Color.Empty);
        TextRenderer.DrawText(g, valor, Tema.Numero, new Rectangle(x + (ponto ? d + Tema.Px(7) : 0), topo + Tema.Px(18), w, Tema.Px(27)), ponto ? Tema.Texto : cor, f);
    }
}
}
'@
