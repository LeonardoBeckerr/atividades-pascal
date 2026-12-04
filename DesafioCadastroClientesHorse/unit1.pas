unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Windows, WinINet, IniFiles, DB, memds,
  fpjson, jsonparser, LazUTF8,
  Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, ComCtrls, DBGrids;

type

  TApiCnpj = (apiBrasilApi, apiCnpjWs);

  { TForm1 }

  TForm1 = class(TForm)
    btnConsultar: TButton;
    btnExcluir: TButton;
    btnListarTodos: TButton;
    btnNovo: TButton;
    btnPesquisar: TButton;
    btnSalvar: TButton;
    btnTestarApi: TButton;
    chkCnpjWs: TCheckBox;
    chkApiBrasil: TCheckBox;
    dbgClientes: TDBGrid;
    dsClientes: TDataSource;
    edtAtividade: TEdit;
    edtBairro: TEdit;
    edtApiUrl: TEdit;
    edtCep: TEdit;
    edtCnae: TEdit;
    edtCnpj: TEdit;
    edtCnpjFicha: TEdit;
    edtDataAbertura: TEdit;
    edtEmail: TEdit;
    edtEndereco: TEdit;
    edtEstado: TEdit;
    edtMunicipio: TEdit;
    edtNomeFantasia: TEdit;
    edtNumero: TEdit;
    edtPesquisa: TEdit;
    edtRazaoSocial: TEdit;
    edtSituacao: TEdit;
    edtTelefone: TEdit;
    gbDados: TGroupBox;
    gbFichaCliente: TGroupBox;
    lblApi: TLabel;
    lblApiUrl: TLabel;
    lblAtividade: TLabel;
    lblBairro: TLabel;
    lblCep: TLabel;
    lblCnae: TLabel;
    lblCnpj: TLabel;
    lblCnpjFicha: TLabel;
    lblDataAbertura: TLabel;
    lblEmail: TLabel;
    lblEndereco: TLabel;
    lblEstado: TLabel;
    lblJson: TLabel;
    lblMunicipio: TLabel;
    lblNomeFantasia: TLabel;
    lblNumero: TLabel;
    lblObservacoes: TLabel;
    lblPesquisa: TLabel;
    lblRazaoSocial: TLabel;
    lblSituacao: TLabel;
    lblStatus: TLabel;
    lblSubtitulo: TLabel;
    lblTelefone: TLabel;
    lblTitulo: TLabel;
    memJson: TMemo;
    memObservacoes: TMemo;
    pbProgresso: TProgressBar;
    pnlCampos: TPanel;
    pnlCentro: TPanel;
    pnlClientes: TPanel;
    pnlDados: TPanel;
    pnlJson: TPanel;
    pnlPesquisa: TPanel;
    pnlProgresso: TPanel;
    pnlSuperior: TPanel;
    pnlTopo: TPanel;
    sbStatus: TStatusBar;
    splDivisor: TSplitter;
    splHorizontal: TSplitter;
    procedure btnConsultarClick(Sender: TObject);
    procedure btnExcluirClick(Sender: TObject);
    procedure btnListarTodosClick(Sender: TObject);
    procedure btnNovoClick(Sender: TObject);
    procedure btnPesquisarClick(Sender: TObject);
    procedure btnSalvarClick(Sender: TObject);
    procedure btnTestarApiClick(Sender: TObject);
    procedure chkApiBrasilChange(Sender: TObject);
    procedure chkCnpjWsChange(Sender: TObject);
    procedure dbgClientesCellClick(Column: TColumn);
    procedure edtCnpjKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure edtPesquisaKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
  private
    FClienteEditandoId: Integer;
    FAtualizandoSelecaoApi: Boolean;
    FBufClientes: TMemDataset;

    // Utilitários de validação, formatação e encoding
    function SomenteDigitos(const ATexto: string): string;
    function ValidarCNPJ(const ACNPJ: string): Boolean;
    function FormatarCNPJ(const ACNPJ: string): string;
    function FormatarCEP(const ACEP: string): string;
    function FormatarTelefone(const ATelefone: string): string;
    function FormatarCNAE(const ACnae: string): string;
    function FormatarDataISO(const ADataISO: string): string;
    function LimitarTexto(const ATexto: string; AMaxChars: Integer): string;
    function UrlEncodeParam(const ATexto: string): string;
    function LerCampoJsonStr(AObj: TJSONObject; const AChave: string): string;
    function LerCampoJsonInt(AObj: TJSONObject; const AChave: string): Integer;
    function LerObjetoJson(AObj: TJSONObject; const AChave: string): TJSONObject;

    // Configurações da URL Base da API Horse
    function CaminhoArquivoConfig: string;
    function NormalizarUrlBase(const AUrl: string): string;
    function ObterUrlBaseApi: string;
    procedure CarregarConfiguracoesApi;
    procedure SalvarConfiguracoesApi;

    // Seleção de API de CNPJ e comunicação HTTP (WinINet: GET, POST, PATCH, DELETE)
    function ObterApiSelecionada(out AApi: TApiCnpj): Boolean;
    function NomeApi(AApi: TApiCnpj): string;
    function UrlConsultaApi(AApi: TApiCnpj; const ACnpjLimpo: string): string;
    function ExtrairMensagemErroApi(AJsonData: TJSONData): string;
    procedure AtualizarRotuloApi;
    function ExecutarRequisicaoHTTP(const AMetodo, AUrl, ACorpoEnvio, ANomeApi: string;
      out AStatusCode: Integer; out ACorpoResposta: string; out AErro: string): Boolean;
    procedure PreencherCamposComJsonBrasilApi(AObj: TJSONObject);
    procedure PreencherCamposComJsonCnpjWs(AObj: TJSONObject);
    procedure PreencherCamposComJson(AObj: TJSONObject; AApi: TApiCnpj);
    function MontarJsonClienteDoFormulario(const ACnpjLimpo: string): TJSONObject;
    procedure ExibirResumoJsonDoFormulario;

    // Camada de Dados em Memória (TBufDataset) alimentada pela API Horse
    procedure InicializarDatasetClientes;
    function CnpjJaExisteNaApi(const ACnpjLimpo: string;
      AIgnorarId: Integer; out AIdExistente: Integer): Boolean;
    procedure CarregarClientes(const AFiltro: string = '');
    procedure ConfigurarColunasGrid;
    procedure CnpjFieldGetText(Sender: TField; var aText: string;
      DisplayText: Boolean);
    procedure CarregarRegistroSelecionadoParaEdicao;
    procedure ExcluirClientePorId(AId: Integer; const ARazaoSocial, ACnpj: string);

    // Controle visual do formulário
    procedure LimparFormulario(ALimparBuscaCnpj: Boolean = True);
    procedure AtualizarStatus(const AMensagem: string; AProgresso: Integer = 0);
  public

  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

const
  URL_BRASIL_API_CNPJ = 'https://brasilapi.com.br/api/cnpj/v1/';
  URL_CNPJ_WS = 'https://publica.cnpj.ws/cnpj/';
  URL_PADRAO_API_HORSE = 'http://localhost:9000';
  TIMEOUT_HTTP_MS = 15000;

{ TForm1 }

function TForm1.SomenteDigitos(const ATexto: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(ATexto) do
    if (ATexto[i] >= '0') and (ATexto[i] <= '9') then
      Result := Result + ATexto[i];
end;

function TForm1.ValidarCNPJ(const ACNPJ: string): Boolean;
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

function TForm1.FormatarCNPJ(const ACNPJ: string): string;
var
  D: string;
begin
  D := SomenteDigitos(ACNPJ);
  if Length(D) = 14 then
    Result := Copy(D, 1, 2) + '.' + Copy(D, 3, 3) + '.' + Copy(D, 6, 3) + '/' +
      Copy(D, 9, 4) + '-' + Copy(D, 13, 2)
  else
    Result := Trim(ACNPJ);
end;

function TForm1.FormatarCEP(const ACEP: string): string;
var
  D: string;
begin
  D := SomenteDigitos(ACEP);
  if Length(D) = 8 then
    Result := Copy(D, 1, 5) + '-' + Copy(D, 6, 3)
  else
    Result := Trim(ACEP);
end;

function TForm1.FormatarTelefone(const ATelefone: string): string;
var
  D: string;
begin
  D := SomenteDigitos(ATelefone);
  if Length(D) = 10 then
    Result := '(' + Copy(D, 1, 2) + ') ' + Copy(D, 3, 4) + '-' + Copy(D, 7, 4)
  else if Length(D) = 11 then
    Result := '(' + Copy(D, 1, 2) + ') ' + Copy(D, 3, 5) + '-' + Copy(D, 8, 4)
  else
    Result := Trim(ATelefone);
end;

function TForm1.FormatarCNAE(const ACnae: string): string;
var
  D: string;
begin
  D := SomenteDigitos(ACnae);
  if Length(D) = 7 then
    Result := Copy(D, 1, 4) + '-' + Copy(D, 5, 1) + '/' + Copy(D, 6, 2)
  else
    Result := Trim(ACnae);
end;

function TForm1.FormatarDataISO(const ADataISO: string): string;
var
  S: string;
begin
  S := Trim(ADataISO);
  if (Length(S) >= 10) and (S[5] = '-') and (S[8] = '-') then
    Result := Copy(S, 9, 2) + '/' + Copy(S, 6, 2) + '/' + Copy(S, 1, 4)
  else
    Result := S;
end;

function TForm1.LimitarTexto(const ATexto: string; AMaxChars: Integer): string;
var
  Limpo: string;
begin
  Limpo := Trim(ATexto);
  if UTF8Length(Limpo) > AMaxChars then
    Result := UTF8Copy(Limpo, 1, AMaxChars)
  else
    Result := Limpo;
end;

function TForm1.UrlEncodeParam(const ATexto: string): string;
var
  Utf8Str: RawByteString;
  i: Integer;
  Ch: AnsiChar;
begin
  Result := '';
  Utf8Str := UTF8Encode(ATexto);
  for i := 1 to Length(Utf8Str) do
  begin
    Ch := Utf8Str[i];
    if Ch in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.', '~'] then
      Result := Result + Ch
    else if Ch = ' ' then
      Result := Result + '%20'
    else
      Result := Result + '%' + IntToHex(Ord(Ch), 2);
  end;
end;

function TForm1.LerCampoJsonStr(AObj: TJSONObject; const AChave: string): string;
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

function TForm1.LerCampoJsonInt(AObj: TJSONObject; const AChave: string): Integer;
var
  Item: TJSONData;
begin
  Result := 0;
  if AObj = nil then
    Exit;

  Item := AObj.Find(AChave);
  if (Item = nil) or (Item.JSONType = jtNull) then
    Exit;

  if Item.JSONType = jtNumber then
    Result := Item.AsInteger
  else
    TryStrToInt(Trim(Item.AsString), Result);
end;

function TForm1.LerObjetoJson(AObj: TJSONObject; const AChave: string): TJSONObject;
var
  Item: TJSONData;
begin
  Result := nil;
  if AObj = nil then
    Exit;

  Item := AObj.Find(AChave);
  if (Item <> nil) and (Item is TJSONObject) then
    Result := TJSONObject(Item);
end;

function TForm1.CaminhoArquivoConfig: string;
begin
  Result := ExtractFilePath(Application.ExeName) + 'config.ini';
end;

function TForm1.NormalizarUrlBase(const AUrl: string): string;
begin
  Result := Trim(AUrl);
  while (Result <> '') and (Result[Length(Result)] = '/') do
    Delete(Result, Length(Result), 1);
end;

function TForm1.ObterUrlBaseApi: string;
begin
  Result := NormalizarUrlBase(edtApiUrl.Text);
  if Result = '' then
    raise Exception.Create('Informe a URL base da API Horse nas configurações (ex: http://localhost:9000).');
end;

procedure TForm1.CarregarConfiguracoesApi;
var
  Ini: TIniFile;
  UrlSalva: string;
begin
  Ini := TIniFile.Create(CaminhoArquivoConfig);
  try
    UrlSalva := NormalizarUrlBase(Ini.ReadString('API', 'BaseUrl', URL_PADRAO_API_HORSE));
    if UrlSalva = '' then
      UrlSalva := URL_PADRAO_API_HORSE;
    edtApiUrl.Text := UrlSalva;
    if not FileExists(CaminhoArquivoConfig) then
      Ini.WriteString('API', 'BaseUrl', UrlSalva);
  finally
    Ini.Free;
  end;
end;

procedure TForm1.SalvarConfiguracoesApi;
var
  Ini: TIniFile;
  UrlNorm: string;
begin
  UrlNorm := ObterUrlBaseApi;
  edtApiUrl.Text := UrlNorm;

  Ini := TIniFile.Create(CaminhoArquivoConfig);
  try
    Ini.WriteString('API', 'BaseUrl', UrlNorm);
  finally
    Ini.Free;
  end;
end;

function TForm1.ObterApiSelecionada(out AApi: TApiCnpj): Boolean;
begin
  if chkApiBrasil.Checked and (not chkCnpjWs.Checked) then
  begin
    AApi := apiBrasilApi;
    Result := True;
  end
  else if chkCnpjWs.Checked and (not chkApiBrasil.Checked) then
  begin
    AApi := apiCnpjWs;
    Result := True;
  end
  else
  begin
    AApi := apiBrasilApi;
    Result := False;
  end;
end;

function TForm1.NomeApi(AApi: TApiCnpj): string;
begin
  case AApi of
    apiBrasilApi: Result := 'BrasilAPI';
    apiCnpjWs: Result := 'CNPJ.ws';
  end;
end;

function TForm1.UrlConsultaApi(AApi: TApiCnpj; const ACnpjLimpo: string): string;
begin
  case AApi of
    apiBrasilApi: Result := URL_BRASIL_API_CNPJ + ACnpjLimpo;
    apiCnpjWs: Result := URL_CNPJ_WS + ACnpjLimpo;
  end;
end;

function TForm1.ExtrairMensagemErroApi(AJsonData: TJSONData): string;
var
  Obj: TJSONObject;
  Titulo, Detalhes: string;
begin
  Result := '';
  if (AJsonData = nil) or (not (AJsonData is TJSONObject)) then
    Exit;

  Obj := TJSONObject(AJsonData);

  // Padrão CNPJ.ws: { "status": 429, "titulo": "...", "detalhes": "..." }
  Titulo := LerCampoJsonStr(Obj, 'titulo');
  Detalhes := LerCampoJsonStr(Obj, 'detalhes');
  if (Titulo <> '') and (Detalhes <> '') then
    Exit(Titulo + ': ' + Detalhes);
  if Detalhes <> '' then
    Exit(Detalhes);
  if Titulo <> '' then
    Exit(Titulo);

  // Padrão API Horse: { "erro": "..." }
  Result := LerCampoJsonStr(Obj, 'erro');
  if Result <> '' then
    Exit;

  // Padrão BrasilAPI: { "message": "..." }
  Result := LerCampoJsonStr(Obj, 'message');
  if Result = '' then
    Result := LerCampoJsonStr(Obj, 'error');
end;

procedure TForm1.AtualizarRotuloApi;
begin
  if chkCnpjWs.Checked and (not chkApiBrasil.Checked) then
    lblJson.Caption := 'JSON Retornado pela CNPJ.ws:'
  else if chkApiBrasil.Checked and (not chkCnpjWs.Checked) then
    lblJson.Caption := 'JSON Retornado pela BrasilAPI:'
  else
    lblJson.Caption := 'JSON Retornado pela API (selecione BrasilAPI ou CNPJ.ws):';
end;

function TForm1.ExecutarRequisicaoHTTP(const AMetodo, AUrl, ACorpoEnvio, ANomeApi: string;
  out AStatusCode: Integer; out ACorpoResposta: string; out AErro: string): Boolean;
var
  hSession, hConnect, hRequest: HINTERNET;
  UrlComp: URL_COMPONENTSA;
  HostBuf, PathBuf, ExtraBuf, SchemeBuf: array[0..1023] of AnsiChar;
  ObjectName, Headers: AnsiString;
  BodyUtf8, RawUtf8: RawByteString;
  Flags, StatusCode, BufLen, Index, BytesLidos, TimeoutVal, LastErr: DWORD;
  Buffer: array[0..8191] of Byte;
  Stream: TMemoryStream;
  Enviou: BOOL;
  PtrBody: Pointer;
  LenBody: DWORD;
begin
  Result := False;
  AStatusCode := 0;
  ACorpoResposta := '';
  AErro := '';

  FillChar(UrlComp, SizeOf(UrlComp), 0);
  FillChar(SchemeBuf, SizeOf(SchemeBuf), 0);
  FillChar(HostBuf, SizeOf(HostBuf), 0);
  FillChar(PathBuf, SizeOf(PathBuf), 0);
  FillChar(ExtraBuf, SizeOf(ExtraBuf), 0);

  UrlComp.dwStructSize := SizeOf(UrlComp);
  UrlComp.lpszScheme := @SchemeBuf[0];
  UrlComp.dwSchemeLength := SizeOf(SchemeBuf) - 1;
  UrlComp.lpszHostName := @HostBuf[0];
  UrlComp.dwHostNameLength := SizeOf(HostBuf) - 1;
  UrlComp.lpszUrlPath := @PathBuf[0];
  UrlComp.dwUrlPathLength := SizeOf(PathBuf) - 1;
  UrlComp.lpszExtraInfo := @ExtraBuf[0];
  UrlComp.dwExtraInfoLength := SizeOf(ExtraBuf) - 1;

  if not InternetCrackUrlA(PAnsiChar(AnsiString(AUrl)), Length(AnsiString(AUrl)), 0, UrlComp) then
  begin
    AErro := 'URL inválida para ' + ANomeApi + ': ' + AUrl;
    Exit;
  end;

  if StrLen(HostBuf) = 0 then
  begin
    AErro := 'Host inválido na URL de ' + ANomeApi + ': ' + AUrl;
    Exit;
  end;

  ObjectName := AnsiString(PathBuf) + AnsiString(ExtraBuf);
  if ObjectName = '' then
    ObjectName := '/';

  hSession := InternetOpenA('CadastroClientesRadioLazarusV2/1.0',
    INTERNET_OPEN_TYPE_PRECONFIG, nil, nil, 0);
  if hSession = nil then
  begin
    AErro := 'Não foi possível inicializar a biblioteca HTTP do Windows (WinINet).';
    Exit;
  end;

  try
    TimeoutVal := TIMEOUT_HTTP_MS;
    InternetSetOptionA(hSession, INTERNET_OPTION_CONNECT_TIMEOUT, @TimeoutVal, SizeOf(TimeoutVal));
    InternetSetOptionA(hSession, INTERNET_OPTION_RECEIVE_TIMEOUT, @TimeoutVal, SizeOf(TimeoutVal));
    InternetSetOptionA(hSession, INTERNET_OPTION_SEND_TIMEOUT, @TimeoutVal, SizeOf(TimeoutVal));

    hConnect := InternetConnectA(hSession, @HostBuf[0], UrlComp.nPort,
      nil, nil, INTERNET_SERVICE_HTTP, 0, 0);
    if hConnect = nil then
    begin
      LastErr := GetLastError;
      AErro := 'Não foi possível conectar em ' + ANomeApi + ' (código ' + IntToStr(LastErr) + ').';
      Exit;
    end;

    try
      Flags := INTERNET_FLAG_RELOAD or INTERNET_FLAG_NO_CACHE_WRITE or
        INTERNET_FLAG_PRAGMA_NOCACHE;
      if UrlComp.nScheme = INTERNET_SCHEME_HTTPS then
        Flags := Flags or INTERNET_FLAG_SECURE;

      hRequest := HttpOpenRequestA(hConnect, PAnsiChar(AnsiString(UpperCase(AMetodo))),
        PAnsiChar(ObjectName), nil, nil, nil, Flags, 0);
      if hRequest = nil then
      begin
        LastErr := GetLastError;
        AErro := 'Falha ao abrir requisição HTTP para ' + ANomeApi + ' (código ' + IntToStr(LastErr) + ').';
        Exit;
      end;

      try
        Headers := 'Accept: application/json' + #13#10;
        PtrBody := nil;
        LenBody := 0;
        if ACorpoEnvio <> '' then
        begin
          Headers := Headers + 'Content-Type: application/json; charset=utf-8' + #13#10;
          BodyUtf8 := UTF8Encode(ACorpoEnvio);
          PtrBody := PAnsiChar(BodyUtf8);
          LenBody := Length(BodyUtf8);
        end;

        Enviou := HttpSendRequestA(hRequest, PAnsiChar(Headers), Length(Headers), PtrBody, LenBody);
        if not Enviou then
        begin
          LastErr := GetLastError;
          case LastErr of
            12002: AErro := 'Tempo limite esgotado ao conectar na ' + ANomeApi + '.';
            12007: AErro := 'Falha ao localizar o servidor de ' + ANomeApi + ' (DNS / sem internet).';
            12029: AErro := 'Não foi possível conectar ao servidor de ' + ANomeApi + ' (verifique se a API está rodando).';
            12030, 12031: AErro := 'A conexão com ' + ANomeApi + ' foi interrompida.';
          else
            AErro := 'Erro de rede ao comunicar com ' + ANomeApi + ' (código ' + IntToStr(LastErr) + ').';
          end;
          Exit;
        end;

        StatusCode := 0;
        BufLen := SizeOf(StatusCode);
        Index := 0;
        if HttpQueryInfoA(hRequest, HTTP_QUERY_STATUS_CODE or HTTP_QUERY_FLAG_NUMBER,
          @StatusCode, BufLen, Index) then
          AStatusCode := Integer(StatusCode);

        Stream := TMemoryStream.Create;
        try
          repeat
            BytesLidos := 0;
            if not InternetReadFile(hRequest, @Buffer[0], SizeOf(Buffer), BytesLidos) then
            begin
              LastErr := GetLastError;
              AErro := 'Erro ao ler a resposta de ' + ANomeApi + ' (código ' + IntToStr(LastErr) + ').';
              Exit;
            end;
            if BytesLidos > 0 then
              Stream.WriteBuffer(Buffer[0], BytesLidos);
          until BytesLidos = 0;

          if Stream.Size > 0 then
          begin
            SetString(RawUtf8, PAnsiChar(Stream.Memory), Stream.Size);
            SetCodePage(RawUtf8, CP_UTF8, False);
            ACorpoResposta := string(RawUtf8);
          end;
        finally
          Stream.Free;
        end;

        Result := True;
      finally
        InternetCloseHandle(hRequest);
      end;
    finally
      InternetCloseHandle(hConnect);
    end;
  finally
    InternetCloseHandle(hSession);
  end;
end;

procedure TForm1.PreencherCamposComJsonBrasilApi(AObj: TJSONObject);
var
  TipoLogr, Logradouro, Complemento, EnderecoCompleto: string;
  Tel1, Tel2, Telefones, Situacao: string;
begin
  edtCnpjFicha.Text := FormatarCNPJ(LerCampoJsonStr(AObj, 'cnpj'));
  edtRazaoSocial.Text := LerCampoJsonStr(AObj, 'razao_social');
  edtNomeFantasia.Text := LerCampoJsonStr(AObj, 'nome_fantasia');

  Situacao := LerCampoJsonStr(AObj, 'descricao_situacao_cadastral');
  if Situacao = '' then
    Situacao := LerCampoJsonStr(AObj, 'situacao_cadastral');
  edtSituacao.Text := Situacao;

  edtDataAbertura.Text := FormatarDataISO(LerCampoJsonStr(AObj, 'data_inicio_atividade'));
  edtCnae.Text := FormatarCNAE(LerCampoJsonStr(AObj, 'cnae_fiscal'));
  edtAtividade.Text := LerCampoJsonStr(AObj, 'cnae_fiscal_descricao');

  TipoLogr := LerCampoJsonStr(AObj, 'descricao_tipo_de_logradouro');
  Logradouro := LerCampoJsonStr(AObj, 'logradouro');
  Complemento := LerCampoJsonStr(AObj, 'complemento');

  EnderecoCompleto := Trim(TipoLogr + ' ' + Logradouro);
  if Complemento <> '' then
    EnderecoCompleto := EnderecoCompleto + ' - ' + Complemento;
  edtEndereco.Text := EnderecoCompleto;

  edtNumero.Text := LerCampoJsonStr(AObj, 'numero');
  edtBairro.Text := LerCampoJsonStr(AObj, 'bairro');
  edtMunicipio.Text := LerCampoJsonStr(AObj, 'municipio');
  edtEstado.Text := UpperCase(LerCampoJsonStr(AObj, 'uf'));
  edtCep.Text := FormatarCEP(LerCampoJsonStr(AObj, 'cep'));

  Tel1 := FormatarTelefone(LerCampoJsonStr(AObj, 'ddd_telefone_1'));
  Tel2 := FormatarTelefone(LerCampoJsonStr(AObj, 'ddd_telefone_2'));
  Telefones := Tel1;
  if (Tel2 <> '') and (Tel2 <> Tel1) then
  begin
    if Telefones <> '' then
      Telefones := Telefones + ' / ' + Tel2
    else
      Telefones := Tel2;
  end;
  edtTelefone.Text := Telefones;

  edtEmail.Text := LerCampoJsonStr(AObj, 'email');
end;

procedure TForm1.PreencherCamposComJsonCnpjWs(AObj: TJSONObject);
var
  EstabObj, AtivObj, CidadeObj, EstadoObj: TJSONObject;
  CnpjValor, CnaeValor, TipoLogr, Logradouro, Complemento, EnderecoCompleto: string;
  Tel1, Tel2, Telefones: string;
begin
  EstabObj := LerObjetoJson(AObj, 'estabelecimento');
  AtivObj := LerObjetoJson(EstabObj, 'atividade_principal');
  CidadeObj := LerObjetoJson(EstabObj, 'cidade');
  EstadoObj := LerObjetoJson(EstabObj, 'estado');

  CnpjValor := LerCampoJsonStr(EstabObj, 'cnpj');
  if CnpjValor = '' then
    CnpjValor := LerCampoJsonStr(EstabObj, 'cnpj_raiz') +
      LerCampoJsonStr(EstabObj, 'cnpj_ordem') +
      LerCampoJsonStr(EstabObj, 'cnpj_digito_verificador');
  edtCnpjFicha.Text := FormatarCNPJ(CnpjValor);

  edtRazaoSocial.Text := LerCampoJsonStr(AObj, 'razao_social');
  edtNomeFantasia.Text := LerCampoJsonStr(EstabObj, 'nome_fantasia');
  edtSituacao.Text := LerCampoJsonStr(EstabObj, 'situacao_cadastral');
  edtDataAbertura.Text := FormatarDataISO(LerCampoJsonStr(EstabObj, 'data_inicio_atividade'));

  CnaeValor := LerCampoJsonStr(AtivObj, 'id');
  if CnaeValor <> '' then
    edtCnae.Text := FormatarCNAE(CnaeValor)
  else
    edtCnae.Text := LerCampoJsonStr(AtivObj, 'subclasse');
  edtAtividade.Text := LerCampoJsonStr(AtivObj, 'descricao');

  TipoLogr := LerCampoJsonStr(EstabObj, 'tipo_logradouro');
  Logradouro := LerCampoJsonStr(EstabObj, 'logradouro');
  Complemento := LerCampoJsonStr(EstabObj, 'complemento');

  EnderecoCompleto := Trim(TipoLogr + ' ' + Logradouro);
  if Complemento <> '' then
    EnderecoCompleto := EnderecoCompleto + ' - ' + Complemento;
  edtEndereco.Text := EnderecoCompleto;

  edtNumero.Text := LerCampoJsonStr(EstabObj, 'numero');
  edtBairro.Text := LerCampoJsonStr(EstabObj, 'bairro');
  edtMunicipio.Text := LerCampoJsonStr(CidadeObj, 'nome');
  edtEstado.Text := UpperCase(LerCampoJsonStr(EstadoObj, 'sigla'));
  edtCep.Text := FormatarCEP(LerCampoJsonStr(EstabObj, 'cep'));

  Tel1 := LerCampoJsonStr(EstabObj, 'telefone1');
  if Tel1 <> '' then
    Tel1 := FormatarTelefone(LerCampoJsonStr(EstabObj, 'ddd1') + Tel1);

  Tel2 := LerCampoJsonStr(EstabObj, 'telefone2');
  if Tel2 <> '' then
    Tel2 := FormatarTelefone(LerCampoJsonStr(EstabObj, 'ddd2') + Tel2);

  Telefones := Tel1;
  if (Tel2 <> '') and (Tel2 <> Tel1) then
  begin
    if Telefones <> '' then
      Telefones := Telefones + ' / ' + Tel2
    else
      Telefones := Tel2;
  end;
  edtTelefone.Text := Telefones;

  edtEmail.Text := LerCampoJsonStr(EstabObj, 'email');
end;

procedure TForm1.PreencherCamposComJson(AObj: TJSONObject; AApi: TApiCnpj);
begin
  case AApi of
    apiBrasilApi: PreencherCamposComJsonBrasilApi(AObj);
    apiCnpjWs: PreencherCamposComJsonCnpjWs(AObj);
  end;
end;

function TForm1.MontarJsonClienteDoFormulario(const ACnpjLimpo: string): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('cnpj', ACnpjLimpo);
  Result.Add('razao_social', LimitarTexto(edtRazaoSocial.Text, 200));
  Result.Add('nome_fantasia', LimitarTexto(edtNomeFantasia.Text, 200));
  Result.Add('situacao_cadastral', LimitarTexto(edtSituacao.Text, 50));
  Result.Add('data_abertura', LimitarTexto(edtDataAbertura.Text, 20));
  Result.Add('cnae_principal', LimitarTexto(edtCnae.Text, 20));
  Result.Add('descricao_atividade', LimitarTexto(edtAtividade.Text, 300));
  Result.Add('endereco', LimitarTexto(edtEndereco.Text, 250));
  Result.Add('numero', LimitarTexto(edtNumero.Text, 30));
  Result.Add('bairro', LimitarTexto(edtBairro.Text, 120));
  Result.Add('municipio', LimitarTexto(edtMunicipio.Text, 120));
  Result.Add('estado', LimitarTexto(UpperCase(edtEstado.Text), 2));
  Result.Add('cep', LimitarTexto(FormatarCEP(edtCep.Text), 10));
  Result.Add('telefone', LimitarTexto(edtTelefone.Text, 60));
  Result.Add('email', LimitarTexto(edtEmail.Text, 150));
  Result.Add('observacoes', LimitarTexto(memObservacoes.Text, 1000));
end;

procedure TForm1.ExibirResumoJsonDoFormulario;
var
  Obj: TJSONObject;
begin
  Obj := MontarJsonClienteDoFormulario(SomenteDigitos(edtCnpjFicha.Text));
  try
    Obj.Add('id', FClienteEditandoId);
    lblJson.Caption := 'Resumo JSON do Cliente (API Horse):';
    memJson.Text := Obj.FormatJSON([], 2);
    memJson.SelStart := 0;
  finally
    Obj.Free;
  end;
end;

procedure TForm1.InicializarDatasetClientes;
begin
  if FBufClientes <> nil then
    Exit;

  FBufClientes := TMemDataset.Create(Self);
  FBufClientes.FieldDefs.Add('ID', ftInteger);
  FBufClientes.FieldDefs.Add('CNPJ', ftString, 14);
  FBufClientes.FieldDefs.Add('RAZAO_SOCIAL', ftString, 200);
  FBufClientes.FieldDefs.Add('NOME_FANTASIA', ftString, 200);
  FBufClientes.FieldDefs.Add('SITUACAO_CADASTRAL', ftString, 50);
  FBufClientes.FieldDefs.Add('DATA_ABERTURA', ftString, 20);
  FBufClientes.FieldDefs.Add('CNAE_PRINCIPAL', ftString, 20);
  FBufClientes.FieldDefs.Add('DESCRICAO_ATIVIDADE', ftString, 300);
  FBufClientes.FieldDefs.Add('ENDERECO', ftString, 250);
  FBufClientes.FieldDefs.Add('NUMERO', ftString, 30);
  FBufClientes.FieldDefs.Add('BAIRRO', ftString, 120);
  FBufClientes.FieldDefs.Add('MUNICIPIO', ftString, 120);
  FBufClientes.FieldDefs.Add('ESTADO', ftString, 2);
  FBufClientes.FieldDefs.Add('CEP', ftString, 10);
  FBufClientes.FieldDefs.Add('TELEFONE', ftString, 60);
  FBufClientes.FieldDefs.Add('EMAIL', ftString, 150);
  FBufClientes.FieldDefs.Add('OBSERVACOES', ftString, 1000);
  FBufClientes.FieldDefs.Add('DATA_CADASTRO', ftString, 30);
  FBufClientes.Open;

  dsClientes.DataSet := FBufClientes;
end;

function TForm1.CnpjJaExisteNaApi(const ACnpjLimpo: string;
  AIgnorarId: Integer; out AIdExistente: Integer): Boolean;
var
  Url, Corpo, ErroHttp, CnpjItem: string;
  StatusCode, i, IdItem: Integer;
  JsonData: TJSONData;
  Arr: TJSONArray;
  ItemObj: TJSONObject;
begin
  Result := False;
  AIdExistente := 0;
  if ACnpjLimpo = '' then
    Exit;

  Url := ObterUrlBaseApi + '/clientes?q=' + UrlEncodeParam(ACnpjLimpo);
  if not ExecutarRequisicaoHTTP('GET', Url, '', 'API Horse', StatusCode, Corpo, ErroHttp) then
    raise Exception.Create(ErroHttp);

  if StatusCode <> 200 then
    Exit;

  JsonData := GetJSON(Corpo);
  try
    if JsonData is TJSONArray then
    begin
      Arr := TJSONArray(JsonData);
      for i := 0 to Arr.Count - 1 do
      begin
        if Arr.Items[i] is TJSONObject then
        begin
          ItemObj := TJSONObject(Arr.Items[i]);
          CnpjItem := SomenteDigitos(LerCampoJsonStr(ItemObj, 'cnpj'));
          IdItem := LerCampoJsonInt(ItemObj, 'id');
          if (CnpjItem = ACnpjLimpo) and (IdItem <> AIgnorarId) then
          begin
            AIdExistente := IdItem;
            Exit(True);
          end;
        end;
      end;
    end;
  finally
    JsonData.Free;
  end;
end;

procedure TForm1.CnpjFieldGetText(Sender: TField; var aText: string;
  DisplayText: Boolean);
begin
  if DisplayText then
    aText := FormatarCNPJ(Sender.AsString)
  else
    aText := Sender.AsString;
end;

procedure TForm1.ConfigurarColunasGrid;
  procedure AjustarColuna(const ACampo, ATitulo: string; ALargura: Integer;
    AVisivel: Boolean = True);
  var
    i: Integer;
    Col: TColumn;
    Campo: TField;
  begin
    Campo := FBufClientes.FindField(ACampo);
    if Campo <> nil then
    begin
      Campo.DisplayLabel := ATitulo;
      Campo.Visible := AVisivel;
    end;

    for i := 0 to dbgClientes.Columns.Count - 1 do
    begin
      Col := dbgClientes.Columns[i];
      if SameText(Col.FieldName, ACampo) then
      begin
        Col.Title.Caption := ATitulo;
        Col.Width := ALargura;
        Col.Visible := AVisivel;
        Exit;
      end;
    end;
  end;
begin
  if FBufClientes.FindField('CNPJ') <> nil then
    FBufClientes.FieldByName('CNPJ').OnGetText := @CnpjFieldGetText;

  AjustarColuna('ID', 'ID', 45);
  AjustarColuna('CNPJ', 'CNPJ', 140);
  AjustarColuna('RAZAO_SOCIAL', 'Razão Social', 240);
  AjustarColuna('NOME_FANTASIA', 'Nome Fantasia', 180);
  AjustarColuna('SITUACAO_CADASTRAL', 'Situação', 85);
  AjustarColuna('MUNICIPIO', 'Município', 130);
  AjustarColuna('ESTADO', 'UF', 40);
  AjustarColuna('TELEFONE', 'Telefone', 135);
  AjustarColuna('EMAIL', 'E-mail', 165);
  AjustarColuna('OBSERVACOES', 'Observações', 200);
  AjustarColuna('DATA_ABERTURA', 'Abertura', 85);
  AjustarColuna('CNAE_PRINCIPAL', 'CNAE', 80);
  AjustarColuna('DESCRICAO_ATIVIDADE', 'Atividade Econômica', 220);
  AjustarColuna('ENDERECO', 'Endereço', 200);
  AjustarColuna('NUMERO', 'Nº', 55);
  AjustarColuna('BAIRRO', 'Bairro', 120);
  AjustarColuna('CEP', 'CEP', 80);
  AjustarColuna('DATA_CADASTRO', 'Cadastro', 130);
end;

procedure TForm1.CarregarClientes(const AFiltro: string);
var
  FiltroLimpo, Url, Corpo, ErroHttp, MsgApi: string;
  StatusCode, i: Integer;
  JsonData: TJSONData;
  Arr: TJSONArray;
  ItemObj: TJSONObject;
begin
  InicializarDatasetClientes;
  FiltroLimpo := Trim(AFiltro);

  Url := ObterUrlBaseApi + '/clientes';
  if FiltroLimpo <> '' then
    Url := Url + '?q=' + UrlEncodeParam(FiltroLimpo);

  if not ExecutarRequisicaoHTTP('GET', Url, '', 'API Horse', StatusCode, Corpo, ErroHttp) then
    raise Exception.Create(ErroHttp);

  JsonData := nil;
  try
    if Trim(Corpo) <> '' then
    begin
      try
        JsonData := GetJSON(Corpo);
      except
        JsonData := nil;
      end;
    end;

    if StatusCode <> 200 then
    begin
      MsgApi := ExtrairMensagemErroApi(JsonData);
      if MsgApi = '' then
        MsgApi := 'HTTP ' + IntToStr(StatusCode);
      raise Exception.Create('API Horse retornou erro: ' + MsgApi);
    end;

    if (JsonData = nil) or (not (JsonData is TJSONArray)) then
      raise Exception.Create('Resposta inesperada da API Horse em GET /clientes.');

    FBufClientes.DisableControls;
    try
      FBufClientes.Clear(False);
      Arr := TJSONArray(JsonData);
      for i := 0 to Arr.Count - 1 do
      begin
        if Arr.Items[i] is TJSONObject then
        begin
          ItemObj := TJSONObject(Arr.Items[i]);
          FBufClientes.Append;
          FBufClientes.FieldByName('ID').AsInteger := LerCampoJsonInt(ItemObj, 'id');
          FBufClientes.FieldByName('CNPJ').AsString := SomenteDigitos(LerCampoJsonStr(ItemObj, 'cnpj'));
          FBufClientes.FieldByName('RAZAO_SOCIAL').AsString := LerCampoJsonStr(ItemObj, 'razao_social');
          FBufClientes.FieldByName('NOME_FANTASIA').AsString := LerCampoJsonStr(ItemObj, 'nome_fantasia');
          FBufClientes.FieldByName('SITUACAO_CADASTRAL').AsString := LerCampoJsonStr(ItemObj, 'situacao_cadastral');
          FBufClientes.FieldByName('DATA_ABERTURA').AsString := LerCampoJsonStr(ItemObj, 'data_abertura');
          FBufClientes.FieldByName('CNAE_PRINCIPAL').AsString := LerCampoJsonStr(ItemObj, 'cnae_principal');
          FBufClientes.FieldByName('DESCRICAO_ATIVIDADE').AsString := LerCampoJsonStr(ItemObj, 'descricao_atividade');
          FBufClientes.FieldByName('ENDERECO').AsString := LerCampoJsonStr(ItemObj, 'endereco');
          FBufClientes.FieldByName('NUMERO').AsString := LerCampoJsonStr(ItemObj, 'numero');
          FBufClientes.FieldByName('BAIRRO').AsString := LerCampoJsonStr(ItemObj, 'bairro');
          FBufClientes.FieldByName('MUNICIPIO').AsString := LerCampoJsonStr(ItemObj, 'municipio');
          FBufClientes.FieldByName('ESTADO').AsString := LerCampoJsonStr(ItemObj, 'estado');
          FBufClientes.FieldByName('CEP').AsString := LerCampoJsonStr(ItemObj, 'cep');
          FBufClientes.FieldByName('TELEFONE').AsString := LerCampoJsonStr(ItemObj, 'telefone');
          FBufClientes.FieldByName('EMAIL').AsString := LerCampoJsonStr(ItemObj, 'email');
          FBufClientes.FieldByName('OBSERVACOES').AsString := LerCampoJsonStr(ItemObj, 'observacoes');
          FBufClientes.FieldByName('DATA_CADASTRO').AsString := LerCampoJsonStr(ItemObj, 'data_cadastro');
          FBufClientes.Post;
        end;
      end;
      FBufClientes.First;
    finally
      FBufClientes.EnableControls;
    end;

    ConfigurarColunasGrid;
    sbStatus.SimpleText := 'Clientes listados via API Horse: ' + IntToStr(FBufClientes.RecordCount);
  finally
    if JsonData <> nil then
      JsonData.Free;
  end;
end;

procedure TForm1.CarregarRegistroSelecionadoParaEdicao;
begin
  if (FBufClientes = nil) or (not FBufClientes.Active) or FBufClientes.IsEmpty then
    Exit;

  FClienteEditandoId := FBufClientes.FieldByName('ID').AsInteger;
  edtCnpj.Text := FormatarCNPJ(FBufClientes.FieldByName('CNPJ').AsString);
  edtCnpjFicha.Text := FormatarCNPJ(FBufClientes.FieldByName('CNPJ').AsString);
  edtRazaoSocial.Text := FBufClientes.FieldByName('RAZAO_SOCIAL').AsString;
  edtNomeFantasia.Text := FBufClientes.FieldByName('NOME_FANTASIA').AsString;
  edtSituacao.Text := FBufClientes.FieldByName('SITUACAO_CADASTRAL').AsString;
  edtDataAbertura.Text := FBufClientes.FieldByName('DATA_ABERTURA').AsString;
  edtCnae.Text := FBufClientes.FieldByName('CNAE_PRINCIPAL').AsString;
  edtAtividade.Text := FBufClientes.FieldByName('DESCRICAO_ATIVIDADE').AsString;
  edtEndereco.Text := FBufClientes.FieldByName('ENDERECO').AsString;
  edtNumero.Text := FBufClientes.FieldByName('NUMERO').AsString;
  edtBairro.Text := FBufClientes.FieldByName('BAIRRO').AsString;
  edtMunicipio.Text := FBufClientes.FieldByName('MUNICIPIO').AsString;
  edtEstado.Text := FBufClientes.FieldByName('ESTADO').AsString;
  edtCep.Text := FBufClientes.FieldByName('CEP').AsString;
  edtTelefone.Text := FBufClientes.FieldByName('TELEFONE').AsString;
  edtEmail.Text := FBufClientes.FieldByName('EMAIL').AsString;
  memObservacoes.Text := FBufClientes.FieldByName('OBSERVACOES').AsString;

  btnSalvar.Caption := 'Atualizar Cliente';
  ExibirResumoJsonDoFormulario;
  AtualizarStatus('Editando cliente ID ' + IntToStr(FClienteEditandoId) + ' — ' +
    edtRazaoSocial.Text, 100);
end;

procedure TForm1.ExcluirClientePorId(AId: Integer; const ARazaoSocial, ACnpj: string);
var
  Url, Corpo, ErroHttp, MsgApi: string;
  StatusCode: Integer;
  JsonData: TJSONData;
begin
  if AId <= 0 then
    Exit;

  if MessageDlg('Confirmar Exclusão',
    'Deseja realmente excluir o cliente "' + ARazaoSocial + '"' + LineEnding +
    'CNPJ: ' + FormatarCNPJ(ACnpj) + '?',
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;

  try
    AtualizarStatus('Excluindo cliente via DELETE /clientes/' + IntToStr(AId) + '...', 50);
    Url := ObterUrlBaseApi + '/clientes/' + IntToStr(AId);

    if not ExecutarRequisicaoHTTP('DELETE', Url, '', 'API Horse', StatusCode, Corpo, ErroHttp) then
    begin
      AtualizarStatus('Erro ao excluir cliente na API.', 0);
      ShowMessage('Falha ao conectar à API Horse para excluir:' + LineEnding + ErroHttp);
      Exit;
    end;

    if StatusCode <> 200 then
    begin
      MsgApi := '';
      if Trim(Corpo) <> '' then
      begin
        try
          JsonData := GetJSON(Corpo);
          try
            MsgApi := ExtrairMensagemErroApi(JsonData);
          finally
            JsonData.Free;
          end;
        except
        end;
      end;
      AtualizarStatus('Erro ao excluir cliente (HTTP ' + IntToStr(StatusCode) + ').', 0);
      ShowMessage('A API Horse retornou erro ao excluir (HTTP ' + IntToStr(StatusCode) + '):' +
        LineEnding + MsgApi);
      Exit;
    end;

    if FClienteEditandoId = AId then
      LimparFormulario(True);

    CarregarClientes(edtPesquisa.Text);
    AtualizarStatus('Cliente excluído com sucesso via API Horse.', 100);
    ShowMessage('Cliente "' + ARazaoSocial + '" excluído com sucesso!');
  except
    on E: Exception do
    begin
      AtualizarStatus('Erro ao excluir cliente.', 0);
      ShowMessage('Erro ao excluir cliente: ' + E.Message);
    end;
  end;
end;

procedure TForm1.LimparFormulario(ALimparBuscaCnpj: Boolean);
begin
  FClienteEditandoId := 0;
  if ALimparBuscaCnpj then
    edtCnpj.Clear;

  edtCnpjFicha.Clear;
  edtRazaoSocial.Clear;
  edtNomeFantasia.Clear;
  edtSituacao.Clear;
  edtDataAbertura.Clear;
  edtCnae.Clear;
  edtAtividade.Clear;
  edtEndereco.Clear;
  edtNumero.Clear;
  edtBairro.Clear;
  edtMunicipio.Clear;
  edtEstado.Clear;
  edtCep.Clear;
  edtTelefone.Clear;
  edtEmail.Clear;
  memObservacoes.Clear;
  memJson.Clear;

  btnSalvar.Caption := 'Salvar Cliente';
  AtualizarRotuloApi;
  AtualizarStatus('Aguardando consulta ou seleção de cliente.', 0);
end;

procedure TForm1.AtualizarStatus(const AMensagem: string; AProgresso: Integer);
begin
  lblStatus.Caption := 'Status: ' + AMensagem;
  pbProgresso.Position := AProgresso;
  sbStatus.SimpleText := AMensagem;
  Application.ProcessMessages;
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  FClienteEditandoId := 0;
  FAtualizandoSelecaoApi := True;
  try
    chkApiBrasil.Checked := True;
    chkCnpjWs.Checked := False;
  finally
    FAtualizandoSelecaoApi := False;
  end;

  pbProgresso.Min := 0;
  pbProgresso.Max := 100;
  pbProgresso.Position := 0;

  CarregarConfiguracoesApi;
  InicializarDatasetClientes;
  LimparFormulario(True);

  try
    CarregarClientes('');
    AtualizarStatus('Conectado à API Horse (' + ObterUrlBaseApi + '). Pronto para consultar CNPJ.', 0);
  except
    on E: Exception do
    begin
      ConfigurarColunasGrid;
      AtualizarStatus('Aguardando API Horse: ' + E.Message, 0);
    end;
  end;
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  // FBufClientes tem Owner = Self, liberado automaticamente
end;

procedure TForm1.btnConsultarClick(Sender: TObject);
var
  CnpjLimpo, Url, Corpo, ErroHttp, MsgApi, NomeProvedor: string;
  StatusCode, IdExistente: Integer;
  ApiSelecionada: TApiCnpj;
  JsonData: TJSONData;
  JsonObj: TJSONObject;
begin
  if not ObterApiSelecionada(ApiSelecionada) then
  begin
    ShowMessage('Selecione qual API deseja utilizar para a consulta (BrasilAPI ou CNPJ.ws).');
    chkApiBrasil.SetFocus;
    Exit;
  end;

  CnpjLimpo := SomenteDigitos(edtCnpj.Text);
  if CnpjLimpo = '' then
  begin
    ShowMessage('Informe um CNPJ para realizar a consulta.');
    edtCnpj.SetFocus;
    Exit;
  end;

  if not ValidarCNPJ(CnpjLimpo) then
  begin
    AtualizarStatus('CNPJ inválido informado: ' + edtCnpj.Text, 0);
    ShowMessage('CNPJ inválido! Verifique os 14 dígitos e tente novamente.');
    edtCnpj.SetFocus;
    Exit;
  end;

  NomeProvedor := NomeApi(ApiSelecionada);
  edtCnpj.Text := FormatarCNPJ(CnpjLimpo);
  Url := UrlConsultaApi(ApiSelecionada, CnpjLimpo);
  AtualizarRotuloApi;

  btnConsultar.Enabled := False;
  Screen.Cursor := crHourGlass;
  try
    AtualizarStatus('Consultando CNPJ ' + FormatarCNPJ(CnpjLimpo) + ' na ' +
      NomeProvedor + '...', 30);

    if not ExecutarRequisicaoHTTP('GET', Url, '', NomeProvedor, StatusCode, Corpo, ErroHttp) then
    begin
      memJson.Text := '// Erro na requisição HTTP (' + NomeProvedor + '):' +
        LineEnding + '// ' + ErroHttp;
      AtualizarStatus('Falha na consulta à ' + NomeProvedor + '.', 0);
      ShowMessage('Não foi possível consultar a ' + NomeProvedor + ':' +
        LineEnding + ErroHttp);
      Exit;
    end;

    AtualizarStatus('Resposta da ' + NomeProvedor + ' recebida (HTTP ' +
      IntToStr(StatusCode) + '). Processando JSON...', 70);

    JsonData := nil;
    try
      if Trim(Corpo) <> '' then
      begin
        try
          JsonData := GetJSON(Corpo);
          memJson.Text := JsonData.FormatJSON([], 2);
        except
          memJson.Text := Corpo;
        end;
        memJson.SelStart := 0;
      end
      else
        memJson.Clear;

      if StatusCode <> 200 then
      begin
        MsgApi := ExtrairMensagemErroApi(JsonData);

        AtualizarStatus(NomeProvedor + ' retornou HTTP ' + IntToStr(StatusCode), 0);
        case StatusCode of
          400:
            ShowMessage('CNPJ inválido segundo a ' + NomeProvedor + '.' +
              LineEnding + MsgApi);
          404:
            ShowMessage('CNPJ não encontrado na base da ' + NomeProvedor + '.' +
              LineEnding + MsgApi);
          429:
            if ApiSelecionada = apiCnpjWs then
              ShowMessage('Limite de consultas da API pública CNPJ.ws atingido (HTTP 429 — até 3 consultas por minuto).' +
                LineEnding + MsgApi + LineEnding +
                'Aguarde alguns segundos ou alterne para a BrasilAPI.')
            else
              ShowMessage('Muitas consultas em sequência na ' + NomeProvedor +
                ' (HTTP 429). Aguarde alguns segundos e tente novamente.' +
                LineEnding + MsgApi);
          500..599:
            ShowMessage('A ' + NomeProvedor + ' está temporariamente indisponível (HTTP ' +
              IntToStr(StatusCode) + '). Tente novamente mais tarde.');
        else
          ShowMessage('Erro inesperado ao consultar a ' + NomeProvedor + ' (HTTP ' +
            IntToStr(StatusCode) + ').' + LineEnding + MsgApi);
        end;
        Exit;
      end;

      if (JsonData = nil) or (not (JsonData is TJSONObject)) then
      begin
        AtualizarStatus('Resposta JSON inválida recebida da ' + NomeProvedor + '.', 0);
        ShowMessage('A resposta da ' + NomeProvedor + ' não é um objeto JSON válido.');
        Exit;
      end;

      JsonObj := TJSONObject(JsonData);
      if (ApiSelecionada = apiCnpjWs) and (LerObjetoJson(JsonObj, 'estabelecimento') = nil) then
      begin
        AtualizarStatus('Resposta incompleta recebida da CNPJ.ws.', 0);
        ShowMessage('A resposta da CNPJ.ws não contém o bloco "estabelecimento".');
        Exit;
      end;

      PreencherCamposComJson(JsonObj, ApiSelecionada);

      // Verifica na API Horse se o CNPJ já está cadastrado (sem travar caso a API esteja offline)
      try
        if FClienteEditandoId > 0 then
        begin
          if (not CnpjJaExisteNaApi(CnpjLimpo, 0, IdExistente)) or
             (IdExistente <> FClienteEditandoId) then
          begin
            FClienteEditandoId := 0;
            btnSalvar.Caption := 'Salvar Cliente';
            memObservacoes.Clear;
          end;
        end;

        if (FClienteEditandoId = 0) and CnpjJaExisteNaApi(CnpjLimpo, 0, IdExistente) then
        begin
          AtualizarStatus('Dados carregados via ' + NomeProvedor +
            ' (CNPJ já cadastrado na API — ID ' + IntToStr(IdExistente) + ').', 100);
          ShowMessage('Dados consultados com sucesso via ' + NomeProvedor + '!' + LineEnding +
            'Atenção: este CNPJ já está cadastrado na API (ID ' +
            IntToStr(IdExistente) + '). Para alterar os dados, selecione o cliente na grade.');
        end
        else
        begin
          AtualizarStatus('Consulta concluída via ' + NomeProvedor +
            '! Confira os dados, adicione observações e salve.', 100);
        end;
      except
        AtualizarStatus('Consulta concluída via ' + NomeProvedor +
          '! Conecte à API Horse para salvar o cliente.', 100);
      end;
    finally
      JsonData.Free;
    end;
  finally
    Screen.Cursor := crDefault;
    btnConsultar.Enabled := True;
  end;
end;

procedure TForm1.btnSalvarClick(Sender: TObject);
var
  CnpjLimpo, RazaoSocial, Url, Metodo, CorpoEnvio, CorpoResp, ErroHttp, MsgApi: string;
  StatusCode, NovoId: Integer;
  PayloadObj: TJSONObject;
  RespData: TJSONData;
begin
  CnpjLimpo := SomenteDigitos(edtCnpjFicha.Text);
  if CnpjLimpo = '' then
    CnpjLimpo := SomenteDigitos(edtCnpj.Text);

  if not ValidarCNPJ(CnpjLimpo) then
  begin
    ShowMessage('Informe ou consulte um CNPJ válido antes de salvar.');
    edtCnpj.SetFocus;
    Exit;
  end;

  RazaoSocial := Trim(edtRazaoSocial.Text);
  if RazaoSocial = '' then
  begin
    ShowMessage('A Razão Social é obrigatória. Consulte um CNPJ ou preencha o campo.');
    edtRazaoSocial.SetFocus;
    Exit;
  end;

  PayloadObj := MontarJsonClienteDoFormulario(CnpjLimpo);
  try
    CorpoEnvio := PayloadObj.AsJSON;
  finally
    PayloadObj.Free;
  end;

  if FClienteEditandoId = 0 then
  begin
    Metodo := 'POST';
    Url := ObterUrlBaseApi + '/clientes';
  end
  else
  begin
    Metodo := 'PATCH';
    Url := ObterUrlBaseApi + '/clientes/' + IntToStr(FClienteEditandoId);
  end;

  try
    AtualizarStatus('Enviando ' + Metodo + ' para a API Horse...', 40);

    if not ExecutarRequisicaoHTTP(Metodo, Url, CorpoEnvio, 'API Horse',
      StatusCode, CorpoResp, ErroHttp) then
    begin
      AtualizarStatus('Erro ao comunicar com a API Horse.', 0);
      ShowMessage('Erro ao enviar dados para a API Horse:' + LineEnding + ErroHttp);
      Exit;
    end;

    RespData := nil;
    if Trim(CorpoResp) <> '' then
    begin
      try
        RespData := GetJSON(CorpoResp);
      except
        RespData := nil;
      end;
    end;

    try
      if (StatusCode <> 200) and (StatusCode <> 201) then
      begin
        MsgApi := ExtrairMensagemErroApi(RespData);
        AtualizarStatus('API Horse retornou HTTP ' + IntToStr(StatusCode) + '.', 0);
        ShowMessage('Não foi possível salvar na API Horse (HTTP ' +
          IntToStr(StatusCode) + '):' + LineEnding + MsgApi);
        Exit;
      end;

      if FClienteEditandoId = 0 then
      begin
        NovoId := 0;
        if (RespData <> nil) and (RespData is TJSONObject) then
          NovoId := LerCampoJsonInt(TJSONObject(RespData), 'id');

        FClienteEditandoId := NovoId;
        edtCnpjFicha.Text := FormatarCNPJ(CnpjLimpo);
        btnSalvar.Caption := 'Atualizar Cliente';
        CarregarClientes(edtPesquisa.Text);
        AtualizarStatus('Cliente cadastrado via POST /clientes (ID ' + IntToStr(NovoId) + ').', 100);
        ShowMessage('Cliente "' + RazaoSocial + '" cadastrado com sucesso! (ID ' +
          IntToStr(NovoId) + ')');
      end
      else
      begin
        edtCnpjFicha.Text := FormatarCNPJ(CnpjLimpo);
        CarregarClientes(edtPesquisa.Text);
        AtualizarStatus('Cliente ID ' + IntToStr(FClienteEditandoId) +
          ' atualizado via PATCH /clientes/' + IntToStr(FClienteEditandoId) + '.', 100);
        ShowMessage('Alterações do cliente "' + RazaoSocial + '" salvas com sucesso!');
      end;
    finally
      if RespData <> nil then
        RespData.Free;
    end;
  except
    on E: Exception do
    begin
      AtualizarStatus('Erro ao salvar cliente na API Horse.', 0);
      ShowMessage('Erro ao salvar na API Horse: ' + E.Message);
    end;
  end;
end;

procedure TForm1.btnNovoClick(Sender: TObject);
begin
  LimparFormulario(True);
  edtCnpj.SetFocus;
end;

procedure TForm1.btnExcluirClick(Sender: TObject);
begin
  if FClienteEditandoId > 0 then
    ExcluirClientePorId(FClienteEditandoId, edtRazaoSocial.Text, edtCnpjFicha.Text)
  else if (FBufClientes <> nil) and FBufClientes.Active and (not FBufClientes.IsEmpty) then
    ExcluirClientePorId(
      FBufClientes.FieldByName('ID').AsInteger,
      FBufClientes.FieldByName('RAZAO_SOCIAL').AsString,
      FBufClientes.FieldByName('CNPJ').AsString)
  else
    ShowMessage('Selecione um cliente na grade ou carregue um cliente para excluir.');
end;

procedure TForm1.btnTestarApiClick(Sender: TObject);
var
  UrlHealth, Corpo, ErroHttp: string;
  StatusCode: Integer;
begin
  try
    SalvarConfiguracoesApi;
    AtualizarStatus('Testando conexão com a API Horse (' + ObterUrlBaseApi + ')...', 40);

    UrlHealth := ObterUrlBaseApi + '/health';
    if not ExecutarRequisicaoHTTP('GET', UrlHealth, '', 'API Horse', StatusCode, Corpo, ErroHttp) then
    begin
      AtualizarStatus('Falha ao conectar na API Horse.', 0);
      ShowMessage('Configuração salva, mas não foi possível conectar na API Horse:' +
        LineEnding + ErroHttp);
      Exit;
    end;

    if StatusCode <> 200 then
    begin
      AtualizarStatus('API Horse respondeu HTTP ' + IntToStr(StatusCode), 0);
      ShowMessage('A API Horse respondeu com HTTP ' + IntToStr(StatusCode) +
        ' em ' + UrlHealth);
      Exit;
    end;

    CarregarClientes(edtPesquisa.Text);
    AtualizarStatus('Configuração salva e API Horse conectada: ' + ObterUrlBaseApi, 100);
    ShowMessage('Configuração salva e conexão com a API Horse confirmada!' +
      LineEnding + 'URL: ' + ObterUrlBaseApi);
  except
    on E: Exception do
    begin
      AtualizarStatus('Erro ao testar API Horse.', 0);
      ShowMessage('Erro ao testar API Horse: ' + E.Message);
    end;
  end;
end;

procedure TForm1.chkApiBrasilChange(Sender: TObject);
begin
  if FAtualizandoSelecaoApi then
    Exit;

  FAtualizandoSelecaoApi := True;
  try
    if chkApiBrasil.Checked then
      chkCnpjWs.Checked := False;
  finally
    FAtualizandoSelecaoApi := False;
  end;

  AtualizarRotuloApi;
  if chkApiBrasil.Checked then
    AtualizarStatus('API de consulta selecionada: BrasilAPI.', 0)
  else if not chkCnpjWs.Checked then
    AtualizarStatus('Nenhuma API selecionada. Marque BrasilAPI ou CNPJ.ws.', 0);
end;

procedure TForm1.chkCnpjWsChange(Sender: TObject);
begin
  if FAtualizandoSelecaoApi then
    Exit;

  FAtualizandoSelecaoApi := True;
  try
    if chkCnpjWs.Checked then
      chkApiBrasil.Checked := False;
  finally
    FAtualizandoSelecaoApi := False;
  end;

  AtualizarRotuloApi;
  if chkCnpjWs.Checked then
    AtualizarStatus('API de consulta selecionada: CNPJ.ws (limite público: 3 consultas/min).', 0)
  else if not chkApiBrasil.Checked then
    AtualizarStatus('Nenhuma API selecionada. Marque BrasilAPI ou CNPJ.ws.', 0);
end;

procedure TForm1.btnPesquisarClick(Sender: TObject);
begin
  try
    CarregarClientes(edtPesquisa.Text);
    AtualizarStatus('Pesquisa aplicada via API Horse (' +
      IntToStr(FBufClientes.RecordCount) + ' registro(s) encontrado(s)).', 100);
  except
    on E: Exception do
    begin
      AtualizarStatus('Erro ao pesquisar clientes na API.', 0);
      ShowMessage('Erro ao pesquisar na API Horse: ' + E.Message);
    end;
  end;
end;

procedure TForm1.btnListarTodosClick(Sender: TObject);
begin
  edtPesquisa.Clear;
  try
    CarregarClientes('');
    AtualizarStatus('Listando todos os clientes via API Horse (' +
      IntToStr(FBufClientes.RecordCount) + ' registro(s)).', 100);
  except
    on E: Exception do
    begin
      AtualizarStatus('Erro ao listar clientes da API.', 0);
      ShowMessage('Erro ao consultar a API Horse: ' + E.Message);
    end;
  end;
end;

procedure TForm1.dbgClientesCellClick(Column: TColumn);
begin
  CarregarRegistroSelecionadoParaEdicao;
end;

procedure TForm1.edtCnpjKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    Key := 0;
    btnConsultarClick(Sender);
  end;
end;

procedure TForm1.edtPesquisaKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    Key := 0;
    btnPesquisarClick(Sender);
  end;
end;

end.
