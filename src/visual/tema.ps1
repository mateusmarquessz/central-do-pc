# Cores, fontes e componentes desenhados pelo app (C#), no claro e no escuro.

$script:CodigoVisual = @'
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Runtime.InteropServices; using System.Windows.Forms;
namespace CentralDoPC {
public static class Tema {
    public static bool Escuro; public static float Escala = 1f;
    public static Color Fundo, Lateral, Cartao, Borda, Texto, Suave, Destaque, SobreDestaque, Realce;
    public static Font Normal, Forte, Pequena, Titulo, Numero, Icone, IconeGrande;
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int t);
    [DllImport("uxtheme.dll", CharSet = CharSet.Unicode)] static extern int SetWindowTheme(IntPtr h, string a, string b);
    [DllImport("uxtheme.dll", EntryPoint = "#135")] static extern int SetPreferredAppMode(int m);
    [DllImport("user32.dll")] static extern bool PrintWindow(IntPtr h, IntPtr dc, int f);
    [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern bool RedrawWindow(IntPtr h, IntPtr r, IntPtr g, int f);
    // Segura o desenho enquanto muita coisa muda e depois pinta tudo de uma vez, em vez de aos pedaços.
    public static void Congelar(Control c, bool sim) {
        if (!c.IsHandleCreated) return;
        SendMessage(c.Handle, 0x0B, (IntPtr)(sim ? 0 : 1), IntPtr.Zero);
        if (!sim) RedrawWindow(c.Handle, IntPtr.Zero, IntPtr.Zero, 0x1 | 0x4 | 0x80 | 0x100);
    }
    static Color C(int rgb) { return Color.FromArgb(255, (rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255); }
    public static void Dpi() { SetProcessDPIAware(); }
    public static int Px(double v) { return (int)Math.Round(v * Escala); }
    public static void Iniciar(bool escuro) {
        Escuro = escuro;
        using (var g = Graphics.FromHwnd(IntPtr.Zero)) Escala = g.DpiX / 96f;
        if (escuro) { Fundo = C(0x16181D); Lateral = C(0x101216); Cartao = C(0x1E2128); Borda = C(0x2D323C); Texto = C(0xE9EBEF); Suave = C(0xA0A8B5); Destaque = C(0x5B9BFF); SobreDestaque = C(0x0B1220); Realce = C(0x283040); }
        else { Fundo = C(0xF3F5F8); Lateral = C(0xFFFFFF); Cartao = C(0xFFFFFF); Borda = C(0xDFE4EB); Texto = C(0x1A1E26); Suave = C(0x59626F); Destaque = C(0x1F5FD6); SobreDestaque = C(0xFFFFFF); Realce = C(0xE6EEFC); }
        Normal = new Font("Segoe UI", 9.5f); Forte = new Font("Segoe UI Semibold", 9.5f); Pequena = new Font("Segoe UI", 8.5f);
        Titulo = new Font("Segoe UI Semibold", 18f); Numero = new Font("Segoe UI Semibold", 14f);
        string nome = "Segoe Fluent Icons";
        using (var t = new Font(nome, 10f)) if (t.Name != nome) nome = "Segoe MDL2 Assets";
        Icone = new Font(nome, 12f); IconeGrande = new Font(nome, 17f);
        try { SetPreferredAppMode(escuro ? 2 : 3); } catch { }
    }
    public static Color Mistura(Color a, Color b, double p) {
        return Color.FromArgb((int)(a.R * p + b.R * (1 - p)), (int)(a.G * p + b.G * (1 - p)), (int)(a.B * p + b.B * (1 - p)));
    }
    public static GraphicsPath Redondo(RectangleF r, float raio) {
        float d = Math.Max(1f, Math.Min(raio * 2, Math.Min(r.Width, r.Height))); var p = new GraphicsPath();
        p.AddArc(r.X, r.Y, d, d, 180, 90); p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
        p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90); p.AddArc(r.X, r.Bottom - d, d, d, 90, 90); p.CloseFigure(); return p;
    }
    public static void Caixa(Graphics g, RectangleF r, float raio, Color fundo, Color borda) {
        g.SmoothingMode = SmoothingMode.AntiAlias;
        using (var p = Redondo(r, raio)) { using (var b = new SolidBrush(fundo)) g.FillPath(b, p); if (borda != Color.Empty) using (var c = new Pen(borda)) g.DrawPath(c, p); }
        g.SmoothingMode = SmoothingMode.Default;
    }
    public static void Barra(Graphics g, RectangleF r, double fracao, Color cor) {
        Caixa(g, r, r.Height / 2, Borda, Color.Empty);
        fracao = Math.Max(0, Math.Min(1, fracao));
        if (fracao > 0) Caixa(g, new RectangleF(r.X, r.Y, Math.Max(r.Height, (float)(r.Width * fracao)), r.Height), r.Height / 2, cor, Color.Empty);
    }
    public static void Janela(Form f) { int v = Escuro ? 1 : 0; try { if (DwmSetWindowAttribute(f.Handle, 20, ref v, 4) != 0) DwmSetWindowAttribute(f.Handle, 19, ref v, 4); v = ColorTranslator.ToWin32(Lateral); DwmSetWindowAttribute(f.Handle, 35, ref v, 4); v = ColorTranslator.ToWin32(Texto); DwmSetWindowAttribute(f.Handle, 36, ref v, 4); } catch { } }
    public static void Rolagem(Control c) { if (Escuro) try { SetWindowTheme(c.Handle, "DarkMode_Explorer", null); } catch { } }
    public static Bitmap Foto(Form f) {
        var b = new Bitmap(f.Width, f.Height);
        using (var g = Graphics.FromImage(b)) { var dc = g.GetHdc(); PrintWindow(f.Handle, dc, 2); g.ReleaseHdc(dc); }
        return b;
    }
}

public class Botao : Button {
    public bool Principal, Selecionado, Lateral, Compacto; public string Glifo = "";
    bool sobre, apertado;
    public Botao() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); UseMnemonic = false; Cursor = Cursors.Hand; }
    public override Size GetPreferredSize(Size s) {
        var t = TextRenderer.MeasureText(Text, Tema.Forte);
        return new Size(Math.Max(MinimumSize.Width, t.Width + Tema.Px(28) + (Glifo != "" ? Tema.Px(24) : 0)), Tema.Px(Lateral ? 40 : 36));
    }
    protected override void OnMouseEnter(EventArgs e) { sobre = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { sobre = false; apertado = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnMouseDown(MouseEventArgs e) { apertado = true; Invalidate(); base.OnMouseDown(e); }
    protected override void OnMouseUp(MouseEventArgs e) { apertado = false; Invalidate(); base.OnMouseUp(e); }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics; Color atras = Parent != null ? Parent.BackColor : Tema.Fundo; g.Clear(atras);
        var r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f); Color fundo, texto = Tema.Texto, borda = Color.Empty;
        if (Lateral) { fundo = Selecionado ? Tema.Realce : (sobre ? Tema.Mistura(Tema.Realce, atras, .5) : atras); if (!Selecionado) texto = Tema.Suave; }
        else if (Principal) { fundo = Tema.Destaque; texto = Tema.SobreDestaque; if (sobre) fundo = Tema.Mistura(fundo, Tema.Texto, .88); }
        else { fundo = Selecionado ? Tema.Realce : (sobre ? Tema.Mistura(Tema.Realce, Tema.Cartao, .6) : Tema.Cartao); borda = Selecionado ? Tema.Destaque : Tema.Borda; }
        if (apertado) fundo = Tema.Mistura(fundo, atras, .8);
        if (!Enabled) { fundo = Tema.Mistura(fundo, atras, Principal ? .3 : .6); texto = Tema.Mistura(Tema.Suave, atras, .65); }
        Tema.Caixa(g, r, Tema.Px(7), fundo, borda);
        if (Lateral && Selecionado) Tema.Caixa(g, new RectangleF(0, Height * .28f, Tema.Px(3), Height * .44f), Tema.Px(2), Tema.Destaque, Color.Empty);
        var alinhar = TextFormatFlags.VerticalCenter | TextFormatFlags.NoPrefix | TextFormatFlags.EndEllipsis; int x = Tema.Px(14);
        if (Compacto) TextRenderer.DrawText(g, Glifo, Tema.Icone, new Rectangle(0, 0, Width, Height), Selecionado ? Tema.Destaque : texto, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
        else if (Glifo != "") { TextRenderer.DrawText(g, Glifo, Tema.Icone, new Rectangle(x - Tema.Px(4), 0, Tema.Px(28), Height), Selecionado && Lateral ? Tema.Destaque : texto, alinhar | TextFormatFlags.NoPadding); x += Tema.Px(Lateral ? 28 : 24); }
        if (!Lateral && Glifo == "") { x = Tema.Px(6); alinhar |= TextFormatFlags.HorizontalCenter; }
        if (!Compacto) TextRenderer.DrawText(g, Text, Lateral && !Selecionado ? Tema.Normal : Tema.Forte, new Rectangle(x, 0, Width - x - Tema.Px(6), Height), texto, alinhar | TextFormatFlags.NoPadding);
        if (Focused && ShowFocusCues) using (var p = Tema.Redondo(new RectangleF(2.5f, 2.5f, Width - 6, Height - 6), Tema.Px(5))) using (var c = new Pen(Principal ? Tema.SobreDestaque : Tema.Destaque)) { g.SmoothingMode = SmoothingMode.AntiAlias; g.DrawPath(c, p); }
    }
}

// Nome de um grupo do menu lateral. Com o menu recolhido vira só um traço.
public class Secao : Control {
    public bool Compacto;
    public Secao() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); TabStop = false; }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics; g.Clear(Parent.BackColor);
        if (Compacto) { using (var c = new Pen(Tema.Borda)) g.DrawLine(c, Tema.Px(6), Height / 2, Width - Tema.Px(6), Height / 2); return; }
        TextRenderer.DrawText(g, Text, Tema.Pequena, new Rectangle(Tema.Px(10), 0, Width - Tema.Px(10), Height - Tema.Px(2)), Tema.Suave, TextFormatFlags.Bottom | TextFormatFlags.NoPadding | TextFormatFlags.NoPrefix);
    }
}

public class Moldura : Panel {
    public Moldura() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); BackColor = Tema.Cartao; Padding = new Padding(Tema.Px(6)); }
    protected override void OnPaintBackground(PaintEventArgs e) {
        e.Graphics.Clear(Parent != null ? Parent.BackColor : Tema.Fundo);
        Tema.Caixa(e.Graphics, new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f), Tema.Px(9), Tema.Cartao, Tema.Borda);
    }
}

public class Cartao : Control {
    public string Rotulo = "", Valor = "...", Detalhe = "", Situacao = "", Glifo = "", Animacao = ""; public Color Cor = Color.Gray; public double Fracao = -1;
    bool sobre;
    protected override void Dispose(bool d) { if (d) Ritmo.Sair(this); base.Dispose(d); }
    public Cartao() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); }
    protected override void OnMouseEnter(EventArgs e) { sobre = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { sobre = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics; g.Clear(Parent.BackColor); int m = Tema.Px(16), w = Width - 2 * m;
        Tema.Caixa(g, new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f), Tema.Px(9), Tema.Cartao, sobre && Tag != null ? Tema.Destaque : Tema.Borda);
        int q = Tema.Px(38); var ic = new Rectangle(m, m, q, q);
        Tema.Caixa(g, ic, Tema.Px(9), Tema.Mistura(Tema.Destaque, Tema.Cartao, .16), Color.Empty);
        TextRenderer.DrawText(g, Glifo, Tema.IconeGrande, ic, Tema.Destaque, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
        var f = TextFormatFlags.NoPrefix | TextFormatFlags.EndEllipsis | TextFormatFlags.NoPadding;
        int x = m + q + Tema.Px(12); int pw = 0;
        if (Situacao != "") {
            int nome = TextRenderer.MeasureText(g, Rotulo, Tema.Normal).Width, pil = TextRenderer.MeasureText(g, Situacao, Tema.Pequena).Width + Tema.Px(20);
            if (x + nome + pil + m <= Width) pw = Grade.Pilula(g, Situacao, Cor, Width - m, m + q / 2, true);
            else { pw = Tema.Px(9); Tema.Caixa(g, new RectangleF(Width - m - pw, m + q / 2 - pw / 2, pw, pw), pw / 2f, Cor, Color.Empty); }   // janela estreita: só o ponto de cor
        }
        TextRenderer.DrawText(g, Rotulo, Tema.Normal, new Rectangle(x, m, Width - m - x - pw - Tema.Px(6), q), Tema.Suave, f | TextFormatFlags.VerticalCenter);
        if (Valor == "..." && Animacao != "") { Ritmo.Entrar(this); Cenas.Mini(g, Animacao, new RectangleF(m, m + q + Tema.Px(11), w, Math.Min(Tema.Px(54), Height - 2 * m - q - Tema.Px(8))), Ritmo.Agora); return; }   // enquanto não há valor
        if (Animacao != "") Ritmo.Sair(this);
        TextRenderer.DrawText(g, Valor, Tema.Numero, new Rectangle(m, m + q + Tema.Px(9), w, Tema.Px(28)), Tema.Texto, f);
        TextRenderer.DrawText(g, Detalhe, Tema.Pequena, new Rectangle(m, m + q + Tema.Px(38), w, Tema.Px(18)), Tema.Suave, f);
        if (Fracao >= 0) Tema.Barra(g, new RectangleF(m, Height - m - Tema.Px(5), w, Tema.Px(5)), Fracao, Cor);
    }
}

// Texto que ajusta a própria altura conforme a largura da janela.
public class Rotulo : Label {
    public Rotulo() { UseMnemonic = false; AutoSize = false; Dock = DockStyle.Top; }
    void Ajustar() {
        if (Dock != DockStyle.Top || Width < 40) return;
        int h = TextRenderer.MeasureText(Text == "" ? " " : Text, Font, new Size(Width - Padding.Horizontal, 9999), TextFormatFlags.WordBreak | TextFormatFlags.NoPrefix).Height + Padding.Vertical;
        if (h != Height) Height = h;
    }
    protected override void OnSizeChanged(EventArgs e) { base.OnSizeChanged(e); Ajustar(); }
    protected override void OnTextChanged(EventArgs e) { base.OnTextChanged(e); Ajustar(); }
    protected override void OnFontChanged(EventArgs e) { base.OnFontChanged(e); Ajustar(); }
}

// Abas sem as orelhas em cima: quem troca de página é o menu lateral.
public class Paginas : TabControl {
    public Paginas() { TabStop = false; Dock = DockStyle.Fill; SizeMode = TabSizeMode.Fixed; ItemSize = new Size(1, 1); }   // orelhas minimas: com muitas paginas, o Windows mostraria setas de rolagem
    protected override void WndProc(ref Message m) { if (m.Msg == 0x1328) { m.Result = (IntPtr)1; return; } base.WndProc(ref m); }
    public void Ir(TabPage p) { if (p == SelectedTab) return; Tema.Congelar(this, true); try { SelectedTab = p; } finally { Tema.Congelar(this, false); } }
}

public class Andamento : Control {
    Timer t = new Timer(); int passo;
    public Andamento() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true); t.Interval = 30; t.Tick += delegate { passo = (passo + 2) % 140; Invalidate(); }; }
    protected override void OnVisibleChanged(EventArgs e) { base.OnVisibleChanged(e); t.Enabled = Visible; }
    protected override void Dispose(bool d) { if (d) t.Dispose(); base.Dispose(d); }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics; g.Clear(Parent.BackColor); Tema.Caixa(g, new RectangleF(0, 0, Width, Height), Height / 2f, Tema.Borda, Color.Empty);
        float ini = Math.Max(0, (passo - 40) / 100f * Width), fim = Math.Min(Width, passo / 100f * Width);
        if (fim - ini > 1) Tema.Caixa(g, new RectangleF(ini, 0, fim - ini, Height), Height / 2f, Tema.Destaque, Color.Empty);
    }
}

// Tabela. O Tag de cada coluna diz como desenhar: dupla (título + linha suave), pilula, ponto, barra ou link.
public class Grade : DataGridView {
    public double MaximoBarra = 1;
    public string Vazio = "", SemNada = "";   // o que dizer sem nenhuma linha: antes de preencher e depois
    public Cena Cena;   // a animação de carregamento desta tabela
    public Button Contador; string textoContador;   // botão que mostra quantas linhas estão marcadas
    void Contar() {
        if (Contador == null || parado > 0) return;
        if (textoContador == null) textoContador = Contador.Text;
        int n = 0; foreach (DataGridViewRow r in Rows) if (r.Cells[0].Value is bool && (bool)r.Cells[0].Value) n++;
        string t = n == 0 ? textoContador : textoContador.EndsWith("...") ? textoContador.Substring(0, textoContador.Length - 3) + " (" + n + ")..." : textoContador + " (" + n + ")";
        if (Contador.Text != t) Contador.Text = t;
    }
    [DllImport("shlwapi.dll", CharSet = CharSet.Unicode)] static extern int StrCmpLogicalW(string a, string b);
    static bool Numero(object v) { return v is int || v is long || v is double || v is float || v is decimal; }
    // Ordenar por uma coluna: aceita célula vazia, inteiro junto com decimal, e texto com número dentro (9 GB vem antes de 10 GB).
    public static int Comparar(object a, object b) {
        bool va = a == null || a is DBNull, vb = b == null || b is DBNull;
        if (va || vb) return va == vb ? 0 : va ? -1 : 1;
        if (Numero(a) && Numero(b)) return Convert.ToDouble(a).CompareTo(Convert.ToDouble(b));
        if (a.GetType() == b.GetType() && !(a is string) && a is IComparable) return ((IComparable)a).CompareTo(b);
        return StrCmpLogicalW(Convert.ToString(a), Convert.ToString(b));
    }
    protected override void OnSortCompare(DataGridViewSortCompareEventArgs e) {
        e.SortResult = Comparar(e.CellValue1, e.CellValue2);
        if (e.SortResult == 0) e.SortResult = e.RowIndex1.CompareTo(e.RowIndex2);
        e.Handled = true;
    }
    protected override void OnCellValueChanged(DataGridViewCellEventArgs e) { base.OnCellValueChanged(e); if (e.ColumnIndex == 0 && e.RowIndex >= 0) Contar(); }
    protected override void OnCellMouseEnter(DataGridViewCellEventArgs e) {
        base.OnCellMouseEnter(e);
        Cursor = e.RowIndex >= 0 && e.ColumnIndex >= 0 && Columns[e.ColumnIndex].Tag as string == "link" && Convert.ToString(Rows[e.RowIndex].Cells[e.ColumnIndex].Value) != "" ? Cursors.Hand : Cursors.Default;
    }
    protected override void OnPaint(PaintEventArgs e) {
        base.OnPaint(e);
        if (RowCount == 0 && Vazio != "") TextRenderer.DrawText(e.Graphics, Vazio, Tema.Normal, new Rectangle(Tema.Px(40), ColumnHeadersHeight, Width - Tema.Px(80), Math.Max(Tema.Px(60), (Height - ColumnHeadersHeight) * 2 / 3)), Tema.Suave, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.WordBreak | TextFormatFlags.NoPrefix);
    }
    int parado; bool escondi; DataGridViewAutoSizeRowsMode modo;
    // Entre Comecar (que esvazia) e Terminar, a tabela não mede nem desenha: a altura das linhas é calculada uma vez só, no fim.
    public void Comecar() {
        if (parado++ == 0) { modo = AutoSizeRowsMode; escondi = IsHandleCreated && Visible; if (escondi) Tema.Congelar(this, true); AutoSizeRowsMode = DataGridViewAutoSizeRowsMode.None; }
        Rows.Clear();
    }
    public void Terminar() {
        if (parado == 0 || --parado > 0) return;
        AutoSizeRowsMode = modo; if (SemNada != "") Vazio = SemNada; if (escondi) Tema.Congelar(this, false); Contar();
        if (Cena != null && Cena.Cheia) Cena.Parar();
    }
    public Grade() {
        DoubleBuffered = true; Dock = DockStyle.Fill; BorderStyle = BorderStyle.None; BackgroundColor = Tema.Cartao; GridColor = Tema.Borda;
        AllowUserToAddRows = AllowUserToDeleteRows = AllowUserToResizeRows = false; RowHeadersVisible = false; MultiSelect = false;
        SelectionMode = DataGridViewSelectionMode.FullRowSelect; AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.None;
        CellBorderStyle = DataGridViewCellBorderStyle.SingleHorizontal; ColumnHeadersBorderStyle = DataGridViewHeaderBorderStyle.None; EnableHeadersVisualStyles = false;
        ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.DisableResizing; ColumnHeadersHeight = Tema.Px(36);
        var h = ColumnHeadersDefaultCellStyle; h.BackColor = h.SelectionBackColor = Tema.Cartao; h.ForeColor = h.SelectionForeColor = Tema.Suave; h.Font = Tema.Pequena; h.Padding = new Padding(Tema.Px(6), 0, 0, 0); h.WrapMode = DataGridViewTriState.False;
        var c = DefaultCellStyle; c.BackColor = Tema.Cartao; c.ForeColor = c.SelectionForeColor = Tema.Texto; c.SelectionBackColor = Tema.Realce; c.Font = Tema.Normal; c.Padding = new Padding(Tema.Px(6), Tema.Px(7), Tema.Px(6), Tema.Px(7));
        RowTemplate.Height = Tema.Px(34);
    }
    protected override void OnHandleCreated(EventArgs e) { base.OnHandleCreated(e); Tema.Rolagem(this); Tema.Rolagem(VerticalScrollBar); Tema.Rolagem(HorizontalScrollBar); }
    // Reparte a largura pelos pesos, respeitando o mínimo de cada coluna. Reserva sempre o espaço da rolagem, para nada pular.
    public void Repartir() {
        double livre = ClientSize.Width - SystemInformation.VerticalScrollBarWidth - 1, pesos = 0; var soltas = new System.Collections.Generic.List<DataGridViewColumn>();
        foreach (DataGridViewColumn c in Columns) { if (c is DataGridViewCheckBoxColumn) livre -= c.Width; else { soltas.Add(c); pesos += c.FillWeight; } }
        if (livre < 100 || soltas.Count == 0) return;
        var larguras = new System.Collections.Generic.Dictionary<DataGridViewColumn, int>();
        for (bool mudou = true; mudou; ) {
            mudou = false;
            foreach (var c in soltas.ToArray()) if (livre * c.FillWeight / pesos < c.MinimumWidth) { larguras[c] = c.MinimumWidth; livre -= c.MinimumWidth; pesos -= c.FillWeight; soltas.Remove(c); mudou = true; break; }
        }
        foreach (var c in soltas) larguras[c] = Math.Max(c.MinimumWidth, (int)(livre * c.FillWeight / pesos));
        bool igual = true; foreach (var x in larguras) if (x.Key.Width != x.Value) igual = false;
        if (igual) return;
        // Sem isto, cada coluna que muda de largura faria a tabela medir todas as linhas de novo.
        var antes = AutoSizeRowsMode; int topo = FirstDisplayedScrollingRowIndex; bool medir = antes != DataGridViewAutoSizeRowsMode.None;
        if (medir) AutoSizeRowsMode = DataGridViewAutoSizeRowsMode.None;
        foreach (var x in larguras) x.Key.Width = x.Value;
        if (medir) { AutoSizeRowsMode = antes; if (topo > 0 && topo < RowCount) try { FirstDisplayedScrollingRowIndex = topo; } catch (InvalidOperationException) { } }
    }
    protected override void OnSizeChanged(EventArgs e) { base.OnSizeChanged(e); Repartir(); }
    public static int Pilula(Graphics g, string t, Color cor, int x, int meio, bool direita) {
        var s = TextRenderer.MeasureText(g, t, Tema.Pequena, Size.Empty, TextFormatFlags.NoPadding | TextFormatFlags.NoPrefix); int w = s.Width + Tema.Px(18), h = s.Height + Tema.Px(6);
        var r = new Rectangle(direita ? x - w : x, meio - h / 2, w, h);
        Tema.Caixa(g, r, h / 2f, Tema.Mistura(cor, Tema.Cartao, .17), Color.Empty);
        TextRenderer.DrawText(g, t, Tema.Pequena, r, cor, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.NoPrefix);
        return w;
    }
    protected override void OnCellPainting(DataGridViewCellPaintingEventArgs e) {
        base.OnCellPainting(e);
        if (e.Handled || e.RowIndex < 0 || e.ColumnIndex < 0) return;
        string modo = Columns[e.ColumnIndex].Tag as string; var cel = Rows[e.RowIndex].Cells[e.ColumnIndex]; bool caixa = cel is DataGridViewCheckBoxCell;
        var g = e.Graphics; string t = Convert.ToString(e.FormattedValue);
        if (!caixa && (string.IsNullOrEmpty(modo) || t == "")) { e.Paint(e.ClipBounds, DataGridViewPaintParts.All & ~DataGridViewPaintParts.Focus); e.Handled = true; return; }
        e.Paint(e.ClipBounds, DataGridViewPaintParts.Background | DataGridViewPaintParts.SelectionBackground | DataGridViewPaintParts.Border);
        e.Handled = true;
        var b = e.CellBounds; var p = e.CellStyle.Padding; var a = new Rectangle(b.X + p.Left, b.Y + p.Top, b.Width - p.Horizontal, b.Height - p.Vertical); int meio = b.Y + b.Height / 2;
        var marca = Rows[e.RowIndex].DefaultCellStyle.Tag; Color cor = marca is Color ? (Color)marca : Tema.Suave;
        var q = TextFormatFlags.WordBreak | TextFormatFlags.NoPrefix;
        if (caixa) {
            bool sim = e.FormattedValue is bool && (bool)e.FormattedValue; int l = Tema.Px(17); var r = new RectangleF(b.X + (b.Width - l) / 2, meio - l / 2, l, l);
            Tema.Caixa(g, r, Tema.Px(4), sim ? Tema.Destaque : Tema.Cartao, sim ? Tema.Destaque : Tema.Suave);
            if (sim) using (var c = new Pen(Tema.SobreDestaque, Tema.Px(2))) { g.SmoothingMode = SmoothingMode.AntiAlias; g.DrawLines(c, new PointF[] { new PointF(r.X + l * .24f, r.Y + l * .52f), new PointF(r.X + l * .43f, r.Y + l * .71f), new PointF(r.X + l * .77f, r.Y + l * .31f) }); g.SmoothingMode = SmoothingMode.Default; }
        }
        else if (modo == "pilula") Pilula(g, t, cor, a.X, meio, false);
        else if (modo == "link") TextRenderer.DrawText(g, t, Tema.Forte, a, Tema.Destaque, q | TextFormatFlags.VerticalCenter);
        else if (modo == "ponto") {
            int d = Tema.Px(9); Tema.Caixa(g, new RectangleF(a.X - Tema.Px(16), meio - d / 2, d, d), d / 2f, cor, Color.Empty);
            TextRenderer.DrawText(g, t, Tema.Normal, a, Tema.Texto, q | TextFormatFlags.VerticalCenter);
        }
        else if (modo == "barra") {
            double v; double.TryParse(Convert.ToString(e.Value), out v); int h = TextRenderer.MeasureText("0", Tema.Normal).Height;
            TextRenderer.DrawText(g, v.ToString("N0") + " MB", Tema.Normal, new Rectangle(a.X, meio - h + Tema.Px(2), a.Width, h), Tema.Texto, TextFormatFlags.NoPrefix | TextFormatFlags.NoPadding);
            Tema.Barra(g, new RectangleF(a.X, meio + Tema.Px(6), Math.Min(a.Width, Tema.Px(130)), Tema.Px(4)), v / Math.Max(1, MaximoBarra), marca is Color ? cor : Tema.Destaque);
        }
        else {
            int n = t.IndexOf('\n'); string t1 = n < 0 ? t : t.Substring(0, n), t2 = n < 0 ? "" : t.Substring(n + 1); var cab = new Size(a.Width, 9999);
            int h1 = TextRenderer.MeasureText(g, t1, Tema.Forte, cab, q).Height, h2 = t2 == "" ? 0 : TextRenderer.MeasureText(g, t2, Tema.Normal, cab, q).Height;
            int y = Math.Max(b.Y + Tema.Px(3), meio - (h1 + h2) / 2);
            TextRenderer.DrawText(g, t1, Tema.Forte, new Rectangle(a.X, y, a.Width, h1), Tema.Texto, q);
            if (h2 > 0) TextRenderer.DrawText(g, t2, Tema.Normal, new Rectangle(a.X, y + h1, a.Width, h2), Tema.Suave, q);
        }
    }
}
}
'@

function Initialize-Visual {
    if (-not ('CentralDoPC.Tema' -as [type])) { Add-Type -TypeDefinition $script:CodigoVisual -ReferencedAssemblies System.Windows.Forms, System.Drawing }
    [CentralDoPC.Tema]::Dpi()
    $claro = 1
    try { $claro = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction Stop).AppsUseLightTheme } catch { }
    $escuro = if ($Tema -in 'Claro', 'Escuro') { $Tema -eq 'Escuro' } else { $claro -eq 0 }
    [CentralDoPC.Tema]::Iniciar($escuro)
    $cor = { param($h) [System.Drawing.ColorTranslator]::FromHtml($h) }
    $script:Cores = if ($escuro) { @{ Desatualizado = & $cor '#FF7B7B'; Atencao = & $cor '#F2BC4B'; EmDia = & $cor '#4CCB8A'; NaoVerificado = & $cor '#A0A8B5'; Instalado = & $cor '#5B9BFF' } }
                    else { @{ Desatualizado = & $cor '#C02B2B'; Atencao = & $cor '#8A5700'; EmDia = & $cor '#17713F'; NaoVerificado = & $cor '#59626F'; Instalado = & $cor '#1F5FD6' } }
}
