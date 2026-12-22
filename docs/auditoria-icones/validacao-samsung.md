# Preparação da validação no Samsung

APK de teste: `src/mobile/build/app/outputs/flutter-apk/app-debug.apk`, applicationId `com.meusveiculos.meus_veiculos.debug`, versão 1.4.0 (código 6), SHA-256 `6d970c096340072a8cb28583824b149ffb47aaea4347c4ef03dabaf74888d7ab`. Não instalar nem atualizar o aplicativo sem autorização específica. A instalação sobre o debug existente pode afetar o ambiente de UAT; preservar seus dados e não limpar dados, desinstalar, redefinir ou substituir o aplicativo pessoal.

Quando a instalação for autorizada, confirmar antes o pacote e o destino da instalação, sem substituir o aplicativo pessoal. Salvar o valor de `adb shell settings get global stay_on_while_plugged_in`, executar `adb shell svc power stayon usb` e restaurar o valor salvo ao final. Não alterar PIN, biometria ou bloqueio.

No seletor, verificar Kawasaki, Royal Enfield e Shineray no tema escuro, incluindo legibilidade no tamanho efetivo; conferir as mesmas marcas no cadastro, edição, garagem e detalhes. Conferir que Avelloz, Dafra e Haojue continuam com inicial. Usar dados de teste autorizados e não alterar veículos pessoais.

Inspeção preliminar: [simulação dos tamanhos](tamanhos-simulados.png), em escala de 3 pixels por dp, sem reprodução do renderizador ou da densidade reais do aparelho. Cadastro/edição usam círculo de 32 dp; outras telas usam 40, 42, 44 e 52 dp, com imagem ocupando 66% do círculo. Honda Motos e Shineray são reconhecíveis pela forma; Kawasaki e especialmente Royal Enfield possuem letras pequenas em 32 dp. Confirmar a legibilidade no Samsung antes de dar essa parte por validada.
