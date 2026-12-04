program ApiClientesHorse;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  Classes, SysUtils, IniFiles, Horse, uClientesService, uClientesRoutes;

var
  Ini: TIniFile;
  CaminhoConfig, CaminhoBancoPadrao, CaminhoBanco: string;
  Porta: Integer;
  Service: TClientesService;
begin
  CaminhoConfig := ExtractFilePath(ParamStr(0)) + 'api_config.ini';
  CaminhoBancoPadrao := ExpandFileName(
    ExtractFilePath(ParamStr(0)) + '..\DesafioCadastroClientesCNPJ\CLIENTES_RADIO.FDB'
  );

  Ini := TIniFile.Create(CaminhoConfig);
  try
    Porta := Ini.ReadInteger('API', 'Porta', 9000);
    CaminhoBanco := Ini.ReadString('Firebird', 'Database', CaminhoBancoPadrao);
    if not FileExists(CaminhoConfig) then
    begin
      Ini.WriteInteger('API', 'Porta', Porta);
      Ini.WriteString('Firebird', 'Database', CaminhoBanco);
    end;
  finally
    Ini.Free;
  end;

  Service := TClientesService.Create(CaminhoBanco);
  try
    Writeln('==============================================================');
    Writeln('  API Horse - Cadastro de Clientes (Firebird)');
    Writeln('==============================================================');
    Writeln('Porta HTTP : ', Porta);
    Writeln('Base FDB   : ', CaminhoBanco);
    Writeln('Config INI : ', CaminhoConfig);
    Writeln('--------------------------------------------------------------');

    try
      Service.GarantirBancoETabela;
      Writeln('[OK] Conexao com Firebird e tabela CLIENTES verificadas.');
    except
      on E: Exception do
        Writeln('[AVISO] Nao foi possivel conectar ao Firebird na inicializacao: ', E.Message);
    end;

    RegistrarRotasClientes(Service);

    Writeln('Endpoints disponiveis:');
    Writeln('  GET    http://localhost:', Porta, '/health');
    Writeln('  GET    http://localhost:', Porta, '/clientes');
    Writeln('  GET    http://localhost:', Porta, '/clientes/:id');
    Writeln('  POST   http://localhost:', Porta, '/clientes');
    Writeln('  PATCH  http://localhost:', Porta, '/clientes/:id');
    Writeln('  DELETE http://localhost:', Porta, '/clientes/:id');
    Writeln('--------------------------------------------------------------');
    Writeln('Servidor em execucao. Pressione Ctrl+C para encerrar.');

    THorse.Listen(Porta);
  finally
    Service.Free;
  end;
end.
