unit uClientesService;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, DB, IBConnection, SQLDB, fpjson, jsonparser, LazUTF8;

type
  TClientesService = class
  private
    FCaminhoBanco: string;
    FLockSchema: TCriticalSection;
    function CriarConexao(out ATransacao: TSQLTransaction; out AQuery: TSQLQuery): TIBConnection;
    procedure LiberarConexao(AConexao: TIBConnection; ATransacao: TSQLTransaction; AQuery: TSQLQuery);
    function SomenteDigitos(const ATexto: string): string;
    function ValidarCNPJ(const ACNPJ: string): Boolean;
    function LimitarTexto(const ATexto: string; AMaxChars: Integer): string;
    function LerCampoStr(AObj: TJSONObject; const AChave: string): string;
    function CnpjJaExiste(AQuery: TSQLQuery; const ACnpjLimpo: string; AIgnorarId: Integer; out AIdExistente: Integer): Boolean;
    function QueryParaJsonObject(AQuery: TSQLQuery): TJSONObject;
  public
    constructor Create(const ACaminhoBanco: string);
    destructor Destroy; override;
    property CaminhoBanco: string read FCaminhoBanco;

    procedure GarantirBancoETabela;
    function ListarClientes(const AFiltro: string): TJSONArray;
    function ObterClientePorId(AId: Integer): TJSONObject;
    function CriarCliente(ADados: TJSONObject; out AStatusHttp: Integer; out AMsgErro: string): TJSONObject;
    function AtualizarClienteParcial(AId: Integer; ADados: TJSONObject; out AStatusHttp: Integer; out AMsgErro: string): TJSONObject;
    function ExcluirCliente(AId: Integer; out AStatusHttp: Integer; out AMsgErro: string): Boolean;
  end;

implementation

const
  SQL_SELECT_CAMPOS =
    'SELECT ID, CNPJ, RAZAO_SOCIAL, NOME_FANTASIA, SITUACAO_CADASTRAL, ' +
    '       DATA_ABERTURA, CNAE_PRINCIPAL, DESCRICAO_ATIVIDADE, ' +
    '       ENDERECO, NUMERO, BAIRRO, MUNICIPIO, ESTADO, CEP, ' +
    '       TELEFONE, EMAIL, OBSERVACOES, DATA_CADASTRO ' +
    'FROM CLIENTES ';

{ TClientesService }

constructor TClientesService.Create(const ACaminhoBanco: string);
begin
  inherited Create;
  FCaminhoBanco := Trim(ACaminhoBanco);
  FLockSchema := TCriticalSection.Create;
end;

destructor TClientesService.Destroy;
begin
  FLockSchema.Free;
  inherited Destroy;
end;

function TClientesService.SomenteDigitos(const ATexto: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(ATexto) do
    if (ATexto[i] >= '0') and (ATexto[i] <= '9') then
      Result := Result + ATexto[i];
end;

function TClientesService.ValidarCNPJ(const ACNPJ: string): Boolean;
const
  Pesos1: array[1..12] of Integer = (5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2);
  Pesos2: array[1..13] of Integer = (6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2);
var
  Cnpj: string;
  i, Soma, Resto, Digito1, Digito2: Integer;
  TodosIguais: Boolean;
begin
  Cnpj := SomenteDigitos(ACNPJ);
  if Length(Cnpj) <> 14 then
    Exit(False);

  TodosIguais := True;
  for i := 2 to 14 do
    if Cnpj[i] <> Cnpj[1] then
    begin
      TodosIguais := False;
      Break;
    end;
  if TodosIguais then
    Exit(False);

  Soma := 0;
  for i := 1 to 12 do
    Soma := Soma + (Ord(Cnpj[i]) - Ord('0')) * Pesos1[i];
  Resto := Soma mod 11;
  if Resto < 2 then
    Digito1 := 0
  else
    Digito1 := 11 - Resto;

  if Digito1 <> (Ord(Cnpj[13]) - Ord('0')) then
    Exit(False);

  Soma := 0;
  for i := 1 to 13 do
    Soma := Soma + (Ord(Cnpj[i]) - Ord('0')) * Pesos2[i];
  Resto := Soma mod 11;
  if Resto < 2 then
    Digito2 := 0
  else
    Digito2 := 11 - Resto;

  Result := Digito2 = (Ord(Cnpj[14]) - Ord('0'));
end;

function TClientesService.LimitarTexto(const ATexto: string; AMaxChars: Integer): string;
var
  Limpo: string;
begin
  Limpo := Trim(ATexto);
  if UTF8Length(Limpo) > AMaxChars then
    Result := UTF8Copy(Limpo, 1, AMaxChars)
  else
    Result := Limpo;
end;

function TClientesService.LerCampoStr(AObj: TJSONObject; const AChave: string): string;
var
  Item: TJSONData;
begin
  Result := '';
  if AObj = nil then
    Exit;

  Item := AObj.Find(AChave);
  if (Item = nil) or (Item.JSONType = jtNull) then
    Exit;

  case Item.JSONType of
    jtString: Result := Trim(Item.AsString);
    jtNumber: Result := Trim(Item.AsJSON);
    jtBoolean: Result := BoolToStr(Item.AsBoolean, True);
  else
    Result := Trim(Item.AsJSON);
  end;
end;

function TClientesService.CriarConexao(out ATransacao: TSQLTransaction;
  out AQuery: TSQLQuery): TIBConnection;
var
  Pasta: string;
begin
  if FCaminhoBanco = '' then
    raise Exception.Create('Caminho do banco Firebird não configurado.');

  Pasta := ExtractFilePath(FCaminhoBanco);
  if Pasta <> '' then
    ForceDirectories(Pasta);

  Result := TIBConnection.Create(nil);
  ATransacao := TSQLTransaction.Create(nil);
  AQuery := TSQLQuery.Create(nil);
  try
    Result.HostName := 'localhost';
    Result.UserName := 'SYSDBA';
    Result.Password := 'masterkey';
    Result.CharSet := 'UTF8';
    Result.Dialect := 3;
    Result.LoginPrompt := False;
    Result.DatabaseName := FCaminhoBanco;
    Result.Transaction := ATransacao;

    ATransacao.Database := Result;
    AQuery.Database := Result;
    AQuery.Transaction := ATransacao;

    if not FileExists(FCaminhoBanco) then
      Result.CreateDB;

    Result.Connected := True;
  except
    AQuery.Free;
    ATransacao.Free;
    Result.Free;
    raise;
  end;
end;

procedure TClientesService.LiberarConexao(AConexao: TIBConnection;
  ATransacao: TSQLTransaction; AQuery: TSQLQuery);
begin
  if AQuery <> nil then
  begin
    try
      AQuery.Close;
    except
    end;
    AQuery.Free;
  end;

  if ATransacao <> nil then
  begin
    try
      if ATransacao.Active then
        ATransacao.Rollback;
    except
    end;
    ATransacao.Free;
  end;

  if AConexao <> nil then
  begin
    try
      AConexao.Connected := False;
    except
    end;
    AConexao.Free;
  end;
end;

procedure TClientesService.GarantirBancoETabela;
var
  Conexao: TIBConnection;
  Transacao: TSQLTransaction;
  Query: TSQLQuery;
  TabelaExiste, GeneratorExiste, TriggerExiste: Boolean;
  MaxId: Integer;
begin
  FLockSchema.Enter;
  try
    Conexao := CriarConexao(Transacao, Query);
    try
      Query.Close;
      Query.SQL.Text :=
        'SELECT COUNT(*) AS QTD FROM RDB$RELATIONS ' +
        'WHERE TRIM(RDB$RELATION_NAME) = ''CLIENTES''';
      Query.Open;
      TabelaExiste := Query.FieldByName('QTD').AsInteger > 0;
      Query.Close;

      if not TabelaExiste then
      begin
        Query.SQL.Text :=
          'CREATE TABLE CLIENTES (' +
          '  ID INTEGER NOT NULL PRIMARY KEY,' +
          '  CNPJ VARCHAR(14) NOT NULL UNIQUE,' +
          '  RAZAO_SOCIAL VARCHAR(200) NOT NULL,' +
          '  NOME_FANTASIA VARCHAR(200),' +
          '  SITUACAO_CADASTRAL VARCHAR(50),' +
          '  DATA_ABERTURA VARCHAR(20),' +
          '  CNAE_PRINCIPAL VARCHAR(20),' +
          '  DESCRICAO_ATIVIDADE VARCHAR(300),' +
          '  ENDERECO VARCHAR(250),' +
          '  NUMERO VARCHAR(30),' +
          '  BAIRRO VARCHAR(120),' +
          '  MUNICIPIO VARCHAR(120),' +
          '  ESTADO VARCHAR(2),' +
          '  CEP VARCHAR(10),' +
          '  TELEFONE VARCHAR(60),' +
          '  EMAIL VARCHAR(150),' +
          '  OBSERVACOES VARCHAR(1000),' +
          '  DATA_CADASTRO TIMESTAMP DEFAULT CURRENT_TIMESTAMP' +
          ')';
        Query.ExecSQL;
        Transacao.Commit;
      end;

      Query.Close;
      Query.SQL.Text :=
        'SELECT COUNT(*) AS QTD FROM RDB$GENERATORS ' +
        'WHERE TRIM(RDB$GENERATOR_NAME) = ''GEN_CLIENTES_ID''';
      Query.Open;
      GeneratorExiste := Query.FieldByName('QTD').AsInteger > 0;
      Query.Close;

      if not GeneratorExiste then
      begin
        Query.SQL.Text := 'CREATE GENERATOR GEN_CLIENTES_ID';
        Query.ExecSQL;
        Transacao.Commit;

        Query.SQL.Text := 'SELECT COALESCE(MAX(ID), 0) AS MAXID FROM CLIENTES';
        Query.Open;
        MaxId := Query.FieldByName('MAXID').AsInteger;
        Query.Close;

        if MaxId > 0 then
        begin
          Query.SQL.Text := 'SET GENERATOR GEN_CLIENTES_ID TO ' + IntToStr(MaxId);
          Query.ExecSQL;
          Transacao.Commit;
        end;
      end;

      Query.Close;
      Query.SQL.Text :=
        'SELECT COUNT(*) AS QTD FROM RDB$TRIGGERS ' +
        'WHERE TRIM(RDB$TRIGGER_NAME) = ''CLIENTES_BI''';
      Query.Open;
      TriggerExiste := Query.FieldByName('QTD').AsInteger > 0;
      Query.Close;

      if not TriggerExiste then
      begin
        Query.SQL.Text :=
          'CREATE TRIGGER CLIENTES_BI FOR CLIENTES ' +
          'ACTIVE BEFORE INSERT POSITION 0 ' +
          'AS ' +
          'BEGIN ' +
          '  IF (NEW.ID IS NULL) THEN ' +
          '    NEW.ID = GEN_ID(GEN_CLIENTES_ID, 1); ' +
          'END';
        Query.ExecSQL;
        Transacao.Commit;
      end;
    finally
      LiberarConexao(Conexao, Transacao, Query);
    end;
  finally
    FLockSchema.Leave;
  end;
end;

function TClientesService.CnpjJaExiste(AQuery: TSQLQuery;
  const ACnpjLimpo: string; AIgnorarId: Integer; out AIdExistente: Integer): Boolean;
begin
  Result := False;
  AIdExistente := 0;
  if ACnpjLimpo = '' then
    Exit;

  AQuery.Close;
  AQuery.SQL.Text :=
    'SELECT ID FROM CLIENTES ' +
    'WHERE CNPJ = :P_CNPJ AND ID <> :P_IGNORAR_ID';
  AQuery.ParamByName('P_CNPJ').AsString := ACnpjLimpo;
  AQuery.ParamByName('P_IGNORAR_ID').AsInteger := AIgnorarId;
  AQuery.Open;
  if not AQuery.EOF then
  begin
    AIdExistente := AQuery.FieldByName('ID').AsInteger;
    Result := True;
  end;
  AQuery.Close;
end;

function TClientesService.QueryParaJsonObject(AQuery: TSQLQuery): TJSONObject;
var
  DataCad: string;
begin
  Result := TJSONObject.Create;
  Result.Add('id', AQuery.FieldByName('ID').AsInteger);
  Result.Add('cnpj', AQuery.FieldByName('CNPJ').AsString);
  Result.Add('razao_social', AQuery.FieldByName('RAZAO_SOCIAL').AsString);
  Result.Add('nome_fantasia', AQuery.FieldByName('NOME_FANTASIA').AsString);
  Result.Add('situacao_cadastral', AQuery.FieldByName('SITUACAO_CADASTRAL').AsString);
  Result.Add('data_abertura', AQuery.FieldByName('DATA_ABERTURA').AsString);
  Result.Add('cnae_principal', AQuery.FieldByName('CNAE_PRINCIPAL').AsString);
  Result.Add('descricao_atividade', AQuery.FieldByName('DESCRICAO_ATIVIDADE').AsString);
  Result.Add('endereco', AQuery.FieldByName('ENDERECO').AsString);
  Result.Add('numero', AQuery.FieldByName('NUMERO').AsString);
  Result.Add('bairro', AQuery.FieldByName('BAIRRO').AsString);
  Result.Add('municipio', AQuery.FieldByName('MUNICIPIO').AsString);
  Result.Add('estado', AQuery.FieldByName('ESTADO').AsString);
  Result.Add('cep', AQuery.FieldByName('CEP').AsString);
  Result.Add('telefone', AQuery.FieldByName('TELEFONE').AsString);
  Result.Add('email', AQuery.FieldByName('EMAIL').AsString);
  Result.Add('observacoes', AQuery.FieldByName('OBSERVACOES').AsString);

  if AQuery.FieldByName('DATA_CADASTRO').IsNull then
    DataCad := ''
  else
    DataCad := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', AQuery.FieldByName('DATA_CADASTRO').AsDateTime);
  Result.Add('data_cadastro', DataCad);
end;

function TClientesService.ListarClientes(const AFiltro: string): TJSONArray;
var
  Conexao: TIBConnection;
  Transacao: TSQLTransaction;
  Query: TSQLQuery;
  FiltroLimpo, DigitosFiltro: string;
begin
  Result := TJSONArray.Create;
  FiltroLimpo := Trim(AFiltro);
  DigitosFiltro := SomenteDigitos(FiltroLimpo);

  Conexao := CriarConexao(Transacao, Query);
  try
    if FiltroLimpo = '' then
    begin
      Query.SQL.Text := SQL_SELECT_CAMPOS + 'ORDER BY RAZAO_SOCIAL';
    end
    else
    begin
      Query.SQL.Text :=
        SQL_SELECT_CAMPOS +
        'WHERE UPPER(RAZAO_SOCIAL) LIKE UPPER(CAST(:P_TEXTO AS VARCHAR(300))) ' +
        '   OR UPPER(COALESCE(NOME_FANTASIA, '''')) LIKE UPPER(CAST(:P_TEXTO AS VARCHAR(300))) ' +
        '   OR CNPJ LIKE CAST(:P_CNPJ AS VARCHAR(60)) ' +
        'ORDER BY RAZAO_SOCIAL';
      Query.ParamByName('P_TEXTO').AsString := '%' + LimitarTexto(FiltroLimpo, 250) + '%';
      if DigitosFiltro <> '' then
        Query.ParamByName('P_CNPJ').AsString := '%' + LimitarTexto(DigitosFiltro, 50) + '%'
      else
        Query.ParamByName('P_CNPJ').AsString := '%' + LimitarTexto(FiltroLimpo, 50) + '%';
    end;

    Query.Open;
    while not Query.EOF do
    begin
      Result.Add(QueryParaJsonObject(Query));
      Query.Next;
    end;
    Query.Close;
  finally
    LiberarConexao(Conexao, Transacao, Query);
  end;
end;

function TClientesService.ObterClientePorId(AId: Integer): TJSONObject;
var
  Conexao: TIBConnection;
  Transacao: TSQLTransaction;
  Query: TSQLQuery;
begin
  Result := nil;
  Conexao := CriarConexao(Transacao, Query);
  try
    Query.SQL.Text := SQL_SELECT_CAMPOS + 'WHERE ID = :P_ID';
    Query.ParamByName('P_ID').AsInteger := AId;
    Query.Open;
    if not Query.EOF then
      Result := QueryParaJsonObject(Query);
    Query.Close;
  finally
    LiberarConexao(Conexao, Transacao, Query);
  end;
end;

function TClientesService.CriarCliente(ADados: TJSONObject;
  out AStatusHttp: Integer; out AMsgErro: string): TJSONObject;
var
  Conexao: TIBConnection;
  Transacao: TSQLTransaction;
  Query: TSQLQuery;
  CnpjLimpo, RazaoSocial: string;
  IdExistente, NovoId: Integer;
begin
  Result := nil;
  AStatusHttp := 201;
  AMsgErro := '';

  if ADados = nil then
  begin
    AStatusHttp := 400;
    AMsgErro := 'Corpo JSON inválido ou vazio.';
    Exit;
  end;

  CnpjLimpo := SomenteDigitos(LerCampoStr(ADados, 'cnpj'));
  if not ValidarCNPJ(CnpjLimpo) then
  begin
    AStatusHttp := 400;
    AMsgErro := 'CNPJ inválido. Informe os 14 dígitos válidos.';
    Exit;
  end;

  RazaoSocial := LimitarTexto(LerCampoStr(ADados, 'razao_social'), 200);
  if RazaoSocial = '' then
  begin
    AStatusHttp := 400;
    AMsgErro := 'O campo "razao_social" é obrigatório.';
    Exit;
  end;

  Conexao := CriarConexao(Transacao, Query);
  try
    if CnpjJaExiste(Query, CnpjLimpo, 0, IdExistente) then
    begin
      AStatusHttp := 409;
      AMsgErro := 'Já existe um cliente cadastrado com este CNPJ (ID ' +
        IntToStr(IdExistente) + ').';
      Exit;
    end;

    Query.Close;
    Query.SQL.Text :=
      'INSERT INTO CLIENTES (' +
      '  CNPJ, RAZAO_SOCIAL, NOME_FANTASIA, SITUACAO_CADASTRAL, DATA_ABERTURA,' +
      '  CNAE_PRINCIPAL, DESCRICAO_ATIVIDADE, ENDERECO, NUMERO, BAIRRO,' +
      '  MUNICIPIO, ESTADO, CEP, TELEFONE, EMAIL, OBSERVACOES' +
      ') VALUES (' +
      '  :P_CNPJ, :P_RAZAO, :P_FANTASIA, :P_SITUACAO, :P_ABERTURA,' +
      '  :P_CNAE, :P_ATIVIDADE, :P_ENDERECO, :P_NUMERO, :P_BAIRRO,' +
      '  :P_MUNICIPIO, :P_ESTADO, :P_CEP, :P_TELEFONE, :P_EMAIL, :P_OBS' +
      ') RETURNING ID';

    Query.ParamByName('P_CNPJ').AsString := CnpjLimpo;
    Query.ParamByName('P_RAZAO').AsString := RazaoSocial;
    Query.ParamByName('P_FANTASIA').AsString := LimitarTexto(LerCampoStr(ADados, 'nome_fantasia'), 200);
    Query.ParamByName('P_SITUACAO').AsString := LimitarTexto(LerCampoStr(ADados, 'situacao_cadastral'), 50);
    Query.ParamByName('P_ABERTURA').AsString := LimitarTexto(LerCampoStr(ADados, 'data_abertura'), 20);
    Query.ParamByName('P_CNAE').AsString := LimitarTexto(LerCampoStr(ADados, 'cnae_principal'), 20);
    Query.ParamByName('P_ATIVIDADE').AsString := LimitarTexto(LerCampoStr(ADados, 'descricao_atividade'), 300);
    Query.ParamByName('P_ENDERECO').AsString := LimitarTexto(LerCampoStr(ADados, 'endereco'), 250);
    Query.ParamByName('P_NUMERO').AsString := LimitarTexto(LerCampoStr(ADados, 'numero'), 30);
    Query.ParamByName('P_BAIRRO').AsString := LimitarTexto(LerCampoStr(ADados, 'bairro'), 120);
    Query.ParamByName('P_MUNICIPIO').AsString := LimitarTexto(LerCampoStr(ADados, 'municipio'), 120);
    Query.ParamByName('P_ESTADO').AsString := LimitarTexto(UpperCase(LerCampoStr(ADados, 'estado')), 2);
    Query.ParamByName('P_CEP').AsString := LimitarTexto(LerCampoStr(ADados, 'cep'), 10);
    Query.ParamByName('P_TELEFONE').AsString := LimitarTexto(LerCampoStr(ADados, 'telefone'), 60);
    Query.ParamByName('P_EMAIL').AsString := LimitarTexto(LerCampoStr(ADados, 'email'), 150);
    Query.ParamByName('P_OBS').AsString := LimitarTexto(LerCampoStr(ADados, 'observacoes'), 1000);

    Query.Open;
    NovoId := Query.FieldByName('ID').AsInteger;
    Query.Close;
    Transacao.Commit;

    Result := ObterClientePorId(NovoId);
  finally
    LiberarConexao(Conexao, Transacao, Query);
  end;
end;

function TClientesService.AtualizarClienteParcial(AId: Integer;
  ADados: TJSONObject; out AStatusHttp: Integer; out AMsgErro: string): TJSONObject;
var
  Conexao: TIBConnection;
  Transacao: TSQLTransaction;
  Query: TSQLQuery;
  CnpjAtual, RazaoAtual, FantasiaAtual, SituacaoAtual, AberturaAtual: string;
  CnaeAtual, AtividadeAtual, EnderecoAtual, NumeroAtual, BairroAtual: string;
  MunicipioAtual, EstadoAtual, CepAtual, TelefoneAtual, EmailAtual, ObsAtual: string;
  IdExistente: Integer;
begin
  Result := nil;
  AStatusHttp := 200;
  AMsgErro := '';

  if AId <= 0 then
  begin
    AStatusHttp := 400;
    AMsgErro := 'ID inválido para atualização.';
    Exit;
  end;

  if ADados = nil then
  begin
    AStatusHttp := 400;
    AMsgErro := 'Corpo JSON inválido ou vazio.';
    Exit;
  end;

  Conexao := CriarConexao(Transacao, Query);
  try
    Query.SQL.Text := SQL_SELECT_CAMPOS + 'WHERE ID = :P_ID';
    Query.ParamByName('P_ID').AsInteger := AId;
    Query.Open;
    if Query.EOF then
    begin
      Query.Close;
      AStatusHttp := 404;
      AMsgErro := 'Cliente não encontrado para o ID ' + IntToStr(AId) + '.';
      Exit;
    end;

    // Carrega os valores atuais para suportar atualização parcial (PATCH)
    CnpjAtual := Query.FieldByName('CNPJ').AsString;
    RazaoAtual := Query.FieldByName('RAZAO_SOCIAL').AsString;
    FantasiaAtual := Query.FieldByName('NOME_FANTASIA').AsString;
    SituacaoAtual := Query.FieldByName('SITUACAO_CADASTRAL').AsString;
    AberturaAtual := Query.FieldByName('DATA_ABERTURA').AsString;
    CnaeAtual := Query.FieldByName('CNAE_PRINCIPAL').AsString;
    AtividadeAtual := Query.FieldByName('DESCRICAO_ATIVIDADE').AsString;
    EnderecoAtual := Query.FieldByName('ENDERECO').AsString;
    NumeroAtual := Query.FieldByName('NUMERO').AsString;
    BairroAtual := Query.FieldByName('BAIRRO').AsString;
    MunicipioAtual := Query.FieldByName('MUNICIPIO').AsString;
    EstadoAtual := Query.FieldByName('ESTADO').AsString;
    CepAtual := Query.FieldByName('CEP').AsString;
    TelefoneAtual := Query.FieldByName('TELEFONE').AsString;
    EmailAtual := Query.FieldByName('EMAIL').AsString;
    ObsAtual := Query.FieldByName('OBSERVACOES').AsString;
    Query.Close;

    if ADados.Find('cnpj') <> nil then
      CnpjAtual := SomenteDigitos(LerCampoStr(ADados, 'cnpj'));
    if not ValidarCNPJ(CnpjAtual) then
    begin
      AStatusHttp := 400;
      AMsgErro := 'CNPJ inválido.';
      Exit;
    end;

    if ADados.Find('razao_social') <> nil then
      RazaoAtual := LimitarTexto(LerCampoStr(ADados, 'razao_social'), 200);
    if Trim(RazaoAtual) = '' then
    begin
      AStatusHttp := 400;
      AMsgErro := 'O campo "razao_social" não pode ficar vazio.';
      Exit;
    end;

    if CnpjJaExiste(Query, CnpjAtual, AId, IdExistente) then
    begin
      AStatusHttp := 409;
      AMsgErro := 'Já existe outro cliente cadastrado com este CNPJ (ID ' +
        IntToStr(IdExistente) + ').';
      Exit;
    end;

    if ADados.Find('nome_fantasia') <> nil then
      FantasiaAtual := LimitarTexto(LerCampoStr(ADados, 'nome_fantasia'), 200);
    if ADados.Find('situacao_cadastral') <> nil then
      SituacaoAtual := LimitarTexto(LerCampoStr(ADados, 'situacao_cadastral'), 50);
    if ADados.Find('data_abertura') <> nil then
      AberturaAtual := LimitarTexto(LerCampoStr(ADados, 'data_abertura'), 20);
    if ADados.Find('cnae_principal') <> nil then
      CnaeAtual := LimitarTexto(LerCampoStr(ADados, 'cnae_principal'), 20);
    if ADados.Find('descricao_atividade') <> nil then
      AtividadeAtual := LimitarTexto(LerCampoStr(ADados, 'descricao_atividade'), 300);
    if ADados.Find('endereco') <> nil then
      EnderecoAtual := LimitarTexto(LerCampoStr(ADados, 'endereco'), 250);
    if ADados.Find('numero') <> nil then
      NumeroAtual := LimitarTexto(LerCampoStr(ADados, 'numero'), 30);
    if ADados.Find('bairro') <> nil then
      BairroAtual := LimitarTexto(LerCampoStr(ADados, 'bairro'), 120);
    if ADados.Find('municipio') <> nil then
      MunicipioAtual := LimitarTexto(LerCampoStr(ADados, 'municipio'), 120);
    if ADados.Find('estado') <> nil then
      EstadoAtual := LimitarTexto(UpperCase(LerCampoStr(ADados, 'estado')), 2);
    if ADados.Find('cep') <> nil then
      CepAtual := LimitarTexto(LerCampoStr(ADados, 'cep'), 10);
    if ADados.Find('telefone') <> nil then
      TelefoneAtual := LimitarTexto(LerCampoStr(ADados, 'telefone'), 60);
    if ADados.Find('email') <> nil then
      EmailAtual := LimitarTexto(LerCampoStr(ADados, 'email'), 150);
    if ADados.Find('observacoes') <> nil then
      ObsAtual := LimitarTexto(LerCampoStr(ADados, 'observacoes'), 1000);

    Query.Close;
    Query.SQL.Text :=
      'UPDATE CLIENTES SET ' +
      '  CNPJ = :P_CNPJ,' +
      '  RAZAO_SOCIAL = :P_RAZAO,' +
      '  NOME_FANTASIA = :P_FANTASIA,' +
      '  SITUACAO_CADASTRAL = :P_SITUACAO,' +
      '  DATA_ABERTURA = :P_ABERTURA,' +
      '  CNAE_PRINCIPAL = :P_CNAE,' +
      '  DESCRICAO_ATIVIDADE = :P_ATIVIDADE,' +
      '  ENDERECO = :P_ENDERECO,' +
      '  NUMERO = :P_NUMERO,' +
      '  BAIRRO = :P_BAIRRO,' +
      '  MUNICIPIO = :P_MUNICIPIO,' +
      '  ESTADO = :P_ESTADO,' +
      '  CEP = :P_CEP,' +
      '  TELEFONE = :P_TELEFONE,' +
      '  EMAIL = :P_EMAIL,' +
      '  OBSERVACOES = :P_OBS ' +
      'WHERE ID = :P_ID';

    Query.ParamByName('P_ID').AsInteger := AId;
    Query.ParamByName('P_CNPJ').AsString := CnpjAtual;
    Query.ParamByName('P_RAZAO').AsString := RazaoAtual;
    Query.ParamByName('P_FANTASIA').AsString := FantasiaAtual;
    Query.ParamByName('P_SITUACAO').AsString := SituacaoAtual;
    Query.ParamByName('P_ABERTURA').AsString := AberturaAtual;
    Query.ParamByName('P_CNAE').AsString := CnaeAtual;
    Query.ParamByName('P_ATIVIDADE').AsString := AtividadeAtual;
    Query.ParamByName('P_ENDERECO').AsString := EnderecoAtual;
    Query.ParamByName('P_NUMERO').AsString := NumeroAtual;
    Query.ParamByName('P_BAIRRO').AsString := BairroAtual;
    Query.ParamByName('P_MUNICIPIO').AsString := MunicipioAtual;
    Query.ParamByName('P_ESTADO').AsString := EstadoAtual;
    Query.ParamByName('P_CEP').AsString := CepAtual;
    Query.ParamByName('P_TELEFONE').AsString := TelefoneAtual;
    Query.ParamByName('P_EMAIL').AsString := EmailAtual;
    Query.ParamByName('P_OBS').AsString := ObsAtual;
    Query.ExecSQL;
    Transacao.Commit;

    Result := ObterClientePorId(AId);
  finally
    LiberarConexao(Conexao, Transacao, Query);
  end;
end;

function TClientesService.ExcluirCliente(AId: Integer; out AStatusHttp: Integer;
  out AMsgErro: string): Boolean;
var
  Conexao: TIBConnection;
  Transacao: TSQLTransaction;
  Query: TSQLQuery;
begin
  Result := False;
  AStatusHttp := 200;
  AMsgErro := '';

  if AId <= 0 then
  begin
    AStatusHttp := 400;
    AMsgErro := 'ID inválido para exclusão.';
    Exit;
  end;

  Conexao := CriarConexao(Transacao, Query);
  try
    Query.SQL.Text := 'SELECT ID FROM CLIENTES WHERE ID = :P_ID';
    Query.ParamByName('P_ID').AsInteger := AId;
    Query.Open;
    if Query.EOF then
    begin
      Query.Close;
      AStatusHttp := 404;
      AMsgErro := 'Cliente não encontrado para o ID ' + IntToStr(AId) + '.';
      Exit;
    end;
    Query.Close;

    Query.SQL.Text := 'DELETE FROM CLIENTES WHERE ID = :P_ID';
    Query.ParamByName('P_ID').AsInteger := AId;
    Query.ExecSQL;
    Transacao.Commit;
    Result := True;
  finally
    LiberarConexao(Conexao, Transacao, Query);
  end;
end;

end.
