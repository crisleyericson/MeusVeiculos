import 'registros.dart';

/// Fabricante do catálogo embutido (D11). [logo] é o arquivo em
/// `assets/marcas/`; nulo mostra a inicial. Origem e licença de cada imagem em
/// `assets/marcas/ORIGEM.md`.
class Marca {
  const Marca(
    this.nome, {
    this.carro = false,
    this.moto = false,
    this.logo,
    this.logoMoto,
    this.apelidos = const [],
  });

  final String nome;
  final bool carro;
  final bool moto;
  final String? logo;

  /// Logotipo próprio da divisão de motocicletas, quando difere de [logo].
  final String? logoMoto;

  final List<String> apelidos;

  /// Logotipo conforme o tipo do veículo. Sem tipo (cadastros antigos) ou sem
  /// variante para o tipo, vale o logotipo padrão.
  String? logoPara(TipoVeiculo? tipo) =>
      tipo == TipoVeiculo.motocicleta && logoMoto != null ? logoMoto : logo;
}

const marcas = [
  Marca('Audi', carro: true, logo: 'audi'),
  Marca('Avelloz', moto: true),
  Marca('Bajaj', moto: true, logo: 'bajaj'),
  Marca('BMW', carro: true, moto: true, logo: 'bmw'),
  Marca('BYD', carro: true, logo: 'byd'),
  Marca('Chery', carro: true, logo: 'chery', apelidos: ['caoa chery']),
  Marca('Chevrolet', carro: true, logo: 'chevrolet', apelidos: ['gm']),
  Marca('Citroën', carro: true, logo: 'citroen'),
  Marca('Dafra', moto: true),
  Marca('Ducati', moto: true, logo: 'ducati'),
  Marca('Fiat', carro: true, logo: 'fiat'),
  Marca('Ford', carro: true, logo: 'ford'),
  Marca('GWM', carro: true, logo: 'gwm', apelidos: ['great wall', 'haval']),
  Marca('Haojue', moto: true),
  Marca(
    'Harley-Davidson',
    moto: true,
    logo: 'harley-davidson',
    apelidos: ['harley', 'harley davidson'],
  ),
  Marca(
    'Honda',
    carro: true,
    moto: true,
    logo: 'honda',
    logoMoto: 'honda-moto',
  ),
  Marca('Hyundai', carro: true, logo: 'hyundai'),
  Marca('JAC', carro: true, logo: 'jac'),
  Marca('Jeep', carro: true, logo: 'jeep'),
  Marca('Kawasaki', moto: true, logo: 'kawasaki'),
  Marca('Kia', carro: true, logo: 'kia'),
  Marca('KTM', moto: true, logo: 'ktm'),
  Marca('Land Rover', carro: true, logo: 'land-rover', apelidos: ['landrover']),
  Marca('Lexus', carro: true, logo: 'lexus'),
  Marca(
    'Mercedes-Benz',
    carro: true,
    logo: 'mercedes-benz',
    apelidos: ['mercedes', 'mercedes benz'],
  ),
  Marca('Mini', carro: true, logo: 'mini'),
  Marca('Mitsubishi', carro: true, logo: 'mitsubishi'),
  Marca('Nissan', carro: true, logo: 'nissan'),
  Marca('Peugeot', carro: true, logo: 'peugeot'),
  Marca('Porsche', carro: true, logo: 'porsche'),
  Marca('Ram', carro: true, logo: 'ram'),
  Marca('Renault', carro: true, logo: 'renault'),
  Marca(
    'Royal Enfield',
    moto: true,
    logo: 'royal-enfield',
    apelidos: ['royalenfield'],
  ),
  Marca('Shineray', moto: true, logo: 'shineray'),
  Marca('Subaru', carro: true, logo: 'subaru'),
  Marca('Suzuki', carro: true, moto: true, logo: 'suzuki'),
  Marca('Toyota', carro: true, logo: 'toyota'),
  Marca('Triumph', moto: true, logo: 'triumph'),
  Marca('Volkswagen', carro: true, logo: 'volkswagen', apelidos: ['vw']),
  Marca('Volvo', carro: true, logo: 'volvo'),
  Marca('Yamaha', moto: true, logo: 'yamaha'),
];

/// Minúsculas, sem acentos nem espaços nas pontas.
String normalizarTexto(String texto) {
  const com = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const sem = 'aaaaaeeeeiiiiooooouuuuc';
  return texto.trim().toLowerCase().split('').map((c) {
    final i = com.indexOf(c);
    return i < 0 ? c : sem[i];
  }).join();
}

/// A marca do catálogo correspondente ao texto gravado, por nome ou apelido.
Marca? buscarMarca(String? nome) {
  if (nome == null) return null;
  final alvo = normalizarTexto(nome);
  return marcas
      .where(
        (m) => normalizarTexto(m.nome) == alvo || m.apelidos.contains(alvo),
      )
      .firstOrNull;
}

/// Sem tipo, todas; com tipo, só os fabricantes dele. [busca] casa com trecho
/// do nome ou de um apelido.
List<Marca> filtrarMarcas(TipoVeiculo? tipo, [String busca = '']) {
  final alvo = normalizarTexto(busca);
  return [
    for (final m in marcas)
      if ((tipo == null || (tipo == TipoVeiculo.carro ? m.carro : m.moto)) &&
          (normalizarTexto(m.nome).contains(alvo) ||
              m.apelidos.any((a) => a.contains(alvo))))
        m,
  ];
}
