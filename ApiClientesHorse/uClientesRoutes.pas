unit uClientesRoutes;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Horse, fpjson, jsonparser, uClientesService;

procedure RegistrarRotasClientes(AService: TClientesService);

implementation

var
  GService: TClientesService = nil;

procedure EnviarJson(Res: THorseResponse; AStatus: Integer; const AJsonTexto: string);
begin
  Res.ContentType('application/json; charset=utf-8');
  Res.Status(AStatus);
  Res.Send(AJsonTexto);
end;

procedure EnviarErroJson(Res: THorseResponse; AStatus: Integer; const AMensagem: string);
var
  Obj: TJSONObject;
begin
  Obj := TJSONObject.Create;
  try
    Obj.Add('erro', AMensagem);
    Obj.Add('status', AStatus);
    EnviarJson(Res, AStatus, Obj.AsJSON);
  finally
    Obj.Free;
  end;
end;

procedure OnHealth(Req: THorseRequest; Res: THorseResponse; Next: TNextProc);
var
  Obj: TJSONObject;
begin
  Obj := TJSONObject.Create;
  try
    Obj.Add('status', 'ok');
    Obj.Add('servico', 'ApiClientesHorse');
    Obj.Add('banco', GService.CaminhoBanco);
    EnviarJson(Res, 200, Obj.AsJSON);
  finally
    Obj.Free;
  end;
end;

procedure OnListarClientes(Req: THorseRequest; Res: THorseResponse; Next: TNextProc);
var
  Filtro: string;
  Lista: TJSONArray;
begin
  try
    Filtro := '';
    if Req.Query.ContainsKey('q') then
      Filtro := Req.Query.Items['q']
    else if Req.Query.ContainsKey('filtro') then
      Filtro := Req.Query.Items['filtro'];

    Lista := GService.ListarClientes(Filtro);
    try
      EnviarJson(Res, 200, Lista.AsJSON);
    finally
      Lista.Free;
    end;
  except
    on E: Exception do
      EnviarErroJson(Res, 500, 'Erro ao listar clientes: ' + E.Message);
  end;
end;

procedure OnObterCliente(Req: THorseRequest; Res: THorseResponse; Next: TNextProc);
var
  Id: Integer;
  Cliente: TJSONObject;
begin
  if not TryStrToInt(Req.Params['id'], Id) then
  begin
    EnviarErroJson(Res, 400, 'Parâmetro "id" inválido.');
    Exit;
  end;

  try
    Cliente := GService.ObterClientePorId(Id);
    if Cliente = nil then
    begin
      EnviarErroJson(Res, 404, 'Cliente não encontrado.');
      Exit;
    end;

    try
      EnviarJson(Res, 200, Cliente.AsJSON);
    finally
      Cliente.Free;
    end;
  except
    on E: Exception do
      EnviarErroJson(Res, 500, 'Erro ao buscar cliente: ' + E.Message);
  end;
end;

procedure OnCriarCliente(Req: THorseRequest; Res: THorseResponse; Next: TNextProc);
var
  JsonData: TJSONData;
  ClienteCriado: TJSONObject;
  StatusHttp: Integer;
  MsgErro: string;
begin
  JsonData := nil;
  try
    if Trim(Req.Body) = '' then
    begin
      EnviarErroJson(Res, 400, 'Corpo da requisição vazio.');
      Exit;
    end;

    try
      JsonData := GetJSON(Req.Body);
    except
      on E: Exception do
      begin
        EnviarErroJson(Res, 400, 'JSON inválido: ' + E.Message);
        Exit;
      end;
    end;

    if (JsonData = nil) or (not (JsonData is TJSONObject)) then
    begin
      EnviarErroJson(Res, 400, 'O corpo deve ser um objeto JSON.');
      Exit;
    end;

    ClienteCriado := GService.CriarCliente(TJSONObject(JsonData), StatusHttp, MsgErro);
    if ClienteCriado = nil then
    begin
      EnviarErroJson(Res, StatusHttp, MsgErro);
      Exit;
    end;

    try
      EnviarJson(Res, StatusHttp, ClienteCriado.AsJSON);
    finally
      ClienteCriado.Free;
    end;
  except
    on E: Exception do
      EnviarErroJson(Res, 500, 'Erro ao criar cliente: ' + E.Message);
  end;
  if JsonData <> nil then
    JsonData.Free;
end;

procedure OnAtualizarCliente(Req: THorseRequest; Res: THorseResponse; Next: TNextProc);
var
  Id, StatusHttp: Integer;
  JsonData: TJSONData;
  ClienteAtualizado: TJSONObject;
  MsgErro: string;
begin
  if not TryStrToInt(Req.Params['id'], Id) then
  begin
    EnviarErroJson(Res, 400, 'Parâmetro "id" inválido.');
    Exit;
  end;

  JsonData := nil;
  try
    if Trim(Req.Body) = '' then
    begin
      EnviarErroJson(Res, 400, 'Corpo da requisição vazio.');
      Exit;
    end;

    try
      JsonData := GetJSON(Req.Body);
    except
      on E: Exception do
      begin
        EnviarErroJson(Res, 400, 'JSON inválido: ' + E.Message);
        Exit;
      end;
    end;

    if (JsonData = nil) or (not (JsonData is TJSONObject)) then
    begin
      EnviarErroJson(Res, 400, 'O corpo deve ser um objeto JSON.');
      Exit;
    end;

    ClienteAtualizado := GService.AtualizarClienteParcial(Id, TJSONObject(JsonData), StatusHttp, MsgErro);
    if ClienteAtualizado = nil then
    begin
      EnviarErroJson(Res, StatusHttp, MsgErro);
      Exit;
    end;

    try
      EnviarJson(Res, StatusHttp, ClienteAtualizado.AsJSON);
    finally
      ClienteAtualizado.Free;
    end;
  except
    on E: Exception do
      EnviarErroJson(Res, 500, 'Erro ao atualizar cliente: ' + E.Message);
  end;
  if JsonData <> nil then
    JsonData.Free;
end;

procedure OnExcluirCliente(Req: THorseRequest; Res: THorseResponse; Next: TNextProc);
var
  Id, StatusHttp: Integer;
  MsgErro: string;
  Obj: TJSONObject;
begin
  if not TryStrToInt(Req.Params['id'], Id) then
  begin
    EnviarErroJson(Res, 400, 'Parâmetro "id" inválido.');
    Exit;
  end;

  try
    if not GService.ExcluirCliente(Id, StatusHttp, MsgErro) then
    begin
      EnviarErroJson(Res, StatusHttp, MsgErro);
      Exit;
    end;

    Obj := TJSONObject.Create;
    try
      Obj.Add('mensagem', 'Cliente excluído com sucesso.');
      Obj.Add('id', Id);
      EnviarJson(Res, 200, Obj.AsJSON);
    finally
      Obj.Free;
    end;
  except
    on E: Exception do
      EnviarErroJson(Res, 500, 'Erro ao excluir cliente: ' + E.Message);
  end;
end;

procedure RegistrarRotasClientes(AService: TClientesService);
begin
  GService := AService;

  THorse.Get('/health', @OnHealth);
  THorse.Get('/clientes', @OnListarClientes);
  THorse.Get('/clientes/:id', @OnObterCliente);
  THorse.Post('/clientes', @OnCriarCliente);
  THorse.Patch('/clientes/:id', @OnAtualizarCliente);
  THorse.Delete('/clientes/:id', @OnExcluirCliente);
end;

end.
