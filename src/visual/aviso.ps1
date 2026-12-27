# Aviso de temperatura: um quadro no canto da tela que aparece por cima do jogo sem tirar você dele. Entra no mesmo pacote de componentes de tema.ps1.

$script:CodigoVisual += @'

namespace CentralDoPC {
public class Aviso : Form {
    readonly string titulo, texto; readonly Color cor; readonly Timer fim = new Timer();
    public Aviso(string titulo, string texto, Color cor, int segundos) {
        this.titulo = titulo; this.texto = texto; this.cor = cor; Text = titulo; AccessibleName = titulo + ". " + texto;
        FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; StartPosition = FormStartPosition.Manual; BackColor = Tema.Cartao; Cursor = Cursors.Hand;
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true);
        int w = Tema.Px(400), h = TextRenderer.MeasureText(texto, Tema.Normal, new Size(w - Tema.Px(84), 999), TextFormatFlags.WordBreak | TextFormatFlags.NoPrefix | TextFormatFlags.NoPadding).Height;
        ClientSize = new Size(w, Tema.Px(56) + h); var a = Screen.PrimaryScreen.WorkingArea; Location = new Point(a.Right - Width - Tema.Px(16), a.Top + Tema.Px(16));
        fim.Interval = segundos * 1000; fim.Tick += delegate { Close(); }; fim.Start();
    }
    protected override bool ShowWithoutActivation { get { return true; } }
    // Sempre por cima, fora da barra de tarefas e sem nunca receber o foco: clicar nele também não minimiza o jogo.
    protected override CreateParams CreateParams { get { var p = base.CreateParams; p.ExStyle |= 0x08000000 | 0x80 | 0x8; return p; } }
    protected override void OnClick(EventArgs e) { base.OnClick(e); Close(); }
    protected override void Dispose(bool d) { if (d) fim.Dispose(); base.Dispose(d); }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics; g.Clear(Tema.Cartao); using (var c = new Pen(Tema.Borda)) g.DrawRectangle(c, 0, 0, Width - 1, Height - 1);
        using (var b = new SolidBrush(cor)) g.FillRectangle(b, 0, 0, Tema.Px(5), Height);
        TextRenderer.DrawText(g, "\uE9CA", Tema.IconeGrande, new Rectangle(Tema.Px(18), Tema.Px(14), Tema.Px(38), Tema.Px(38)), cor, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
        int x = Tema.Px(68), w = Width - x - Tema.Px(16);
        TextRenderer.DrawText(g, titulo, Tema.Numero, new Rectangle(x, Tema.Px(12), w, Tema.Px(28)), Tema.Texto, TextFormatFlags.NoPadding | TextFormatFlags.NoPrefix | TextFormatFlags.EndEllipsis);
        TextRenderer.DrawText(g, texto, Tema.Normal, new Rectangle(x, Tema.Px(42), w, Height - Tema.Px(44)), Tema.Suave, TextFormatFlags.WordBreak | TextFormatFlags.NoPadding | TextFormatFlags.NoPrefix);
    }
}
}
'@
