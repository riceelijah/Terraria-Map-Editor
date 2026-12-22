using TEdit5.Controls.WorldRenderEngine;

namespace TEdit5.Tests;

public class MacSpriteGlTests
{
    [Test]
    public async Task VertexShaderBecomesCoreProfile()
    {
        var core = MacSpriteGl.CoreShader("attribute vec4 a;\nvarying vec4 v;\nvoid main() { v = a; gl_Position = a; }");

        await Assert.That(core).IsEqualTo(
            "#version 150\nin vec4 a;\nout vec4 v;\nvoid main() { v = a; gl_Position = a; }");
    }

    [Test]
    public async Task FragmentShaderDeclaresItsOutput()
    {
        var core = MacSpriteGl.CoreShader(
            "#version 110\nuniform sampler2D s;\nvarying vec2 v;\nvoid main() { gl_FragColor = texture2D(s, v); }");

        await Assert.That(core).IsEqualTo(
            "#version 150\nout vec4 spriteColor;\nuniform sampler2D s;\nin vec2 v;\nvoid main() { spriteColor = texture(s, v); }");
    }

    [Test]
    public async Task ModernShaderIsUnchanged()
    {
        const string source = "#version 330\nout vec4 c;\nvoid main() { c = vec4(1); }";

        await Assert.That(MacSpriteGl.CoreShader(source)).IsEqualTo(source);
    }
}
