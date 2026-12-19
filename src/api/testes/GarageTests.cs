using MeusVeiculos.Contratos;
using MeusVeiculos.Contratos.Veiculos;
using static System.Net.HttpStatusCode;

namespace MeusVeiculos.Testes;

public class GarageTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    const string Path = "/v1/veiculos";

    [Fact]
    public async Task Isolamento_versao_validacao_e_rollback()
    {
        var owner = new Flow(factory);
        var stranger = new Flow(factory);
        await owner.Create();
        await stranger.Create();
        var (a,_) = await owner.Login();
        var (b,_) = await stranger.Login();
        Assert.Equal(Unauthorized,(await factory.CreateClient().GetAsync(Path)).StatusCode);
        var input = new CriarVeiculoRequest("abc-1234","Teste",true,Guid.NewGuid());
        async Task<VeiculoResponse> Create(HttpClient api,CriarVeiculoRequest data)
        {
            var result = await api.PostAsJsonAsync(Path,data);
            Assert.Equal(Created,result.StatusCode);
            return (await result.Content.ReadFromJsonAsync<VeiculoResponse>())!;
        }
        var v = await Create(a,input);
        Assert.Equal(7,v.Id.Version);
        Assert.Equal(input.IdOffline,v.IdOffline);
        Assert.Equal(owner.Owner,v.ProprietarioId);
        Assert.Empty((await b.GetFromJsonAsync<VeiculoResponse[]>(Path))!);
        var other = await Create(b,input);
        Assert.NotEqual(v.Id,other.Id);
        string url = Path+"/"+v.Id;
        Assert.Equal(NotFound,(await b.GetAsync(url)).StatusCode);
        var edit = new EditarVeiculoRequest("XYZ9876","Outro",v.Versao);
        Assert.Equal(NotFound,(await b.PutAsJsonAsync(url,edit)).StatusCode);
        foreach (var op in new[]{"inativar","recuperar","principal"})
            Assert.Equal(NotFound,(await b.PostAsync($"{url}/{op}?versao={v.Versao}",null)).StatusCode);
        Assert.Equal(NotFound,(await b.GetAsync($"/v1/conta/pendencias/{owner.Owner}/acesso")).StatusCode);
        var sid = (await a.GetFromJsonAsync<SessaoDto[]>("/v1/sessoes"))!.Single().Id;
        Assert.Equal(NotFound,(await b.DeleteAsync("/v1/sessoes/"+sid)).StatusCode);
        Assert.Equal(BadRequest,(await b.PostAsJsonAsync(Path,new {input.Placa,input.Modelo,ProprietarioId=owner.Owner})).StatusCode);
        Assert.Equal(BadRequest,(await a.PutAsJsonAsync(url,edit with { Modelo=" " })).StatusCode);
        Assert.Equal(BadRequest,(await a.PostAsJsonAsync(Path,input with { Placa = null! })).StatusCode);
        Assert.Equal(Conflict,(await a.PostAsJsonAsync(Path,input with { IdOffline = null })).StatusCode);
        Assert.Equal(Conflict,(await a.PostAsJsonAsync(Path,input with { Placa = "ZZZ1234" })).StatusCode);
        Assert.Equal(v,await a.GetFromJsonAsync<VeiculoResponse>(url));
        using (var invalidVersion = new StringContent($"{{\"placa\":\"XYZ9876\",\"modelo\":\"Outro\",\"versao\":\"{v.Versao}\"}}", System.Text.Encoding.UTF8, "application/json"))
            Assert.Equal(BadRequest, (await a.PutAsync(url, invalidVersion)).StatusCode);
        Assert.Equal(v, await a.GetFromJsonAsync<VeiculoResponse>(url));
        var updated = (await (await a.PutAsJsonAsync(url,edit)).Content.ReadFromJsonAsync<VeiculoResponse>())!;
        Assert.Equal(edit.Modelo,updated.Modelo);
        Assert.Equal(Conflict,(await a.PutAsJsonAsync(url,edit)).StatusCode);
        var second = await Create(a,input with { IdOffline=null });
        async Task<VeiculoResponse> Change(string op)
        {
            var item = (await a.GetFromJsonAsync<VeiculoResponse>(url))!;
            return (await (await a.PostAsync($"{url}/{op}?versao={item.Versao}",null)).EnsureSuccessStatusCode()
                .Content.ReadFromJsonAsync<VeiculoResponse>())!;
        }
        Assert.True((await Change("principal")).Principal);
        Assert.False((await a.GetFromJsonAsync<VeiculoResponse>(Path+"/"+second.Id))!.Principal);
        Assert.False((await Change("inativar")).Ativo);
        Assert.True((await Change("recuperar")).Ativo);
        Assert.Equal(other,await b.GetFromJsonAsync<VeiculoResponse>(Path+"/"+other.Id));
    }
}
