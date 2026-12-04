// *************************************************************************** }
//
// Delphi REDIS Client
//
// Copyright c 2015-2025 Daniele Teti
//
// https://github.com/danieleteti/delphiredisclient
//
// ***************************************************************************
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
// http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
//
// ***************************************************************************

unit Redis.Values;

{$IFDEF FPC}
  {$MODE DELPHIUNICODE}
  {$modeswitch advancedrecords}
  {$modeswitch typehelpers}
{$ENDIF}

interface

uses
  SysUtils, JsonDataObjects;

type
  TRedisNullable<T> = record
  private
    FValue: T;
    FSentinel: string;
    function GetValue: T;
    procedure SetValue(const Value: T);
  public
    class function Create(AValue: T): TRedisNullable<T>; overload; static;
    class function Create(AValue: TRedisNullable<T>): TRedisNullable<T>; overload; static;
    class function Empty: TRedisNullable<T>; static;
    function HasValue: Boolean;
    function IsNull: Boolean;
    procedure SetNull;
    class operator Implicit(a: TRedisNullable<T>): T; overload; inline;
    class operator Implicit(a: T): TRedisNullable<T>; overload; inline;
    class operator Implicit(a: Pointer): TRedisNullable<T>; overload; inline;
    property Value: T read GetValue write SetValue;
  end;

  TRedisInteger = TRedisNullable<Integer>;

  TRedisString = TRedisNullable<string>;

  TRedisBytes = TRedisNullable<TBytes>;

  TRedisArray = TRedisNullable<TArray<TRedisString>>;

  TRedisMatrix = TRedisNullable<TArray<TRedisArray>>;

  TRedisRESPArray = TJDOJsonArray;

type
  TRedisStringHelper = record helper for TRedisString
  public
    function ToString: string;
  end;

  TRedisArrayHelper = record helper for TRedisArray
  private
    function GetCount: UInt64;
  protected
    function GetItems(const aIndex: UInt64): TRedisString;
  public
    function ToArray: TArray<string>;
    function Contains(const Value: string): Boolean;
    property Items[const aIndex: UInt64]: TRedisString read GetItems;
    property Count: UInt64 read GetCount;
  end;

  TRedisMatrixHelper = record helper for TRedisMatrix
  private
    function GetCount: UInt64;
  protected
    function GetItems(const aIndex: UInt64): TRedisArray;
  public
    property Items[const aIndex: UInt64]: TRedisArray read GetItems;
    property Count: UInt64 read GetCount;
  end;

  TRedisRESPArrayHelper = class helper for TRedisRESPArray
    function GetMessagesFromStream(
  const StreamName: String; const RaiseExceptionIfNotFound: Boolean = True): TRedisRESPArray;
  end;

{$IFDEF FPC}

  { TUnicodeStringHelper }

  TUnicodeStringHelper = Type Helper for string // string = UnicodeString here
  private
    Function GetChar(AIndex : SizeInt) : Char;
    Function GetLength : SizeInt;
  public
    Class Function Join(const Separator: string; const Values: array of string): string; overload; static;
    Class Function Join(const Separator: string; const Values: array of string; StartIndex: SizeInt; ACount: SizeInt): string; overload; static;
    Class Function ToInteger(const S: string): Integer; overload; static; inline;
    Function DeQuotedString(const AQuoteChar: Char): string;
    Function IsEmpty: Boolean;
    Function Remove(StartIndex: SizeInt): string; overload;
    Function Remove(StartIndex: SizeInt; ACount: SizeInt): string; overload;
    Function Split(const Separators: array of Char): TArray<string>;
    Function Substring(AStartIndex: SizeInt): string; overload;
    Function Substring(AStartIndex: SizeInt; ALen: SizeInt): string; overload;
    Function ToInteger: Integer; overload; inline;
    Function ToLower: string; overload; inline;
    Function Trim: string;
    property Chars[AIndex: SizeInt]: Char read GetChar;
    property Length: SizeInt read GetLength;
  end;
{$ENDIF}

const
  VALUE_IS_NULL = 'Value is null';

implementation

uses
  {$IFDEF FPC} SysConst, {$ENDIF}
  Redis.Commons;

function CheckValue(a, b: TRedisInteger): Boolean; overload; inline;
begin
  Result := a.HasValue and b.HasValue;
end;

function CheckValue(a: TRedisInteger): Boolean; overload; inline;
begin
  Result := a.HasValue;
end;

{ TRedisNullable<T> }

class function TRedisNullable<T>.Create(AValue: T): TRedisNullable<T>;
begin
  Result.Value := AValue;
end;

class function TRedisNullable<T>.Create(
  AValue: TRedisNullable<T>): TRedisNullable<T>;
begin
  if AValue.HasValue then
    Result.Value := AValue.Value
  else
    Result := nil;
end;

class function TRedisNullable<T>.Empty: TRedisNullable<T>;
begin
  Result := nil;
end;

function TRedisNullable<T>.GetValue: T;
begin
  if HasValue then
    Result := FValue
  else
    raise ERedisException.Create(VALUE_IS_NULL);
end;

function TRedisNullable<T>.HasValue: Boolean;
begin
  Result := FSentinel <> '';
end;

class operator TRedisNullable<T>.Implicit(a: TRedisNullable<T>): T;
begin
  Result := a.Value;
end;

class operator TRedisNullable<T>.Implicit(a: T): TRedisNullable<T>;
begin
  Result.Value := a;
end;

class operator TRedisNullable<T>.Implicit(a: Pointer): TRedisNullable<T>;
begin
  Result.SetNull;
end;

function TRedisNullable<T>.IsNull: Boolean;
begin
  Result := not HasValue;
end;

procedure TRedisNullable<T>.SetNull;
begin
  FSentinel := '';
  FValue := default (T);
end;

procedure TRedisNullable<T>.SetValue(const Value: T);
begin
  FSentinel := 'x';
  FValue := Value;
end;

{ TRedisArrayHelper }

function TRedisArrayHelper.Contains(const Value: string): Boolean;
var
  lValue: string;
begin
  Result := False;
  for lValue in Self.Value do
  begin
    if lValue = Value then
      Exit(True);
  end;
end;

function TRedisArrayHelper.GetCount: UInt64;
begin
  Result := Length(Value);
end;

function TRedisArrayHelper.GetItems(const aIndex: UInt64): TRedisString;
begin
  Result := Value[aIndex];
end;

function TRedisArrayHelper.ToArray: TArray<string>;
var
  lItem: TRedisString;
  i: UInt64;
begin
  if IsNull then
    raise ERedisException.Create(VALUE_IS_NULL);
  SetLength(Result, Length(FValue));
  i := 0;
  for lItem in FValue do
  begin
    Result[i] := lItem.ToString;
    inc(i);
  end;
end;

{ TRedisStringHelper }

function TRedisStringHelper.ToString: string;
begin
  if IsNull then
    Exit('(nil)');
  Result := Value;
end;

{ TRedisMatrixHelper }

function TRedisMatrixHelper.GetCount: UInt64;
begin
  Result := Length(Value);
end;

function TRedisMatrixHelper.GetItems(const aIndex: UInt64): TRedisArray;
begin
  Result := FValue[aIndex];
end;

{ TRedisRESPArrayHelper }

function TRedisRESPArrayHelper.GetMessagesFromStream(
  const StreamName: String; const RaiseExceptionIfNotFound: Boolean = True): TRedisRESPArray;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to Self.Count - 1 do
  begin
    if Self.Items[i].Typ <> jdtArray then
    begin
      raise ERedisException.Create('Invalid Structure');
    end
    else
    begin
      if SameText(Self.Items[i].ArrayValue.Items[0].Value, StreamName) then
      begin
        Result := Self.Items[i].ArrayValue.Items[1].ArrayValue;
        Exit;
      end;
    end;
  end;
  if RaiseExceptionIfNotFound then
  begin
    raise ERedisException.Create('Error Message');
  end;
end;

{$IFDEF FPC}
{ TUnicodeStringHelper }

function TUnicodeStringHelper.GetChar(AIndex: SizeInt): Char;
begin
  Result := Self[AIndex + 1];
end;

function TUnicodeStringHelper.GetLength: SizeInt;
begin
  Result := System.Length(Self);
end;

class function TUnicodeStringHelper.Join(const Separator: string;
  const Values: array of string): string;
begin
  Result := Join(Separator, Values, 0, System.Length(Values));
end;

class function TUnicodeStringHelper.Join(const Separator: string;
  const Values: array of string; StartIndex: SizeInt; ACount: SizeInt): string;
var
  I, L, VLen: SizeInt;
begin
  VLen := High(Values);
  If (ACount < 0) or ((StartIndex > 0) and (StartIndex > VLen)) then
    raise ERangeError.Create(SRangeError);
  If (ACount = 0) or (VLen < 0) then
    Result := ''
  else
  begin
    L := StartIndex + ACount - 1;
    if L > Vlen then
      L := VLen;
    Result := Values[StartIndex];
    For I := StartIndex + 1 to L do
      Result := Result + Separator + Values[I];
  end;
end;

class function TUnicodeStringHelper.ToInteger(const S: string): Integer;
begin
  Result := StrToInt(AnsiString(S));
end;

function TUnicodeStringHelper.DeQuotedString(const AQuoteChar: Char): string;
begin
  Result := Self;
  if (System.Length(Result) >= 2) and
    ((Result[1] = AQuoteChar) and (Result[System.Length(Result)] = AQuoteChar)) then
  begin
    Result := Copy(Result, 2, System.Length(Result) - 2);
  end;
end;

function TUnicodeStringHelper.IsEmpty: Boolean;
begin
  Result := (Length = 0);
end;

function TUnicodeStringHelper.Remove(StartIndex: SizeInt): string;
begin
  Result := Remove(StartIndex, Self.Length - StartIndex);
end;

function TUnicodeStringHelper.Remove(StartIndex: SizeInt; ACount: SizeInt): string;
begin
  Result := Self;
  System.Delete(Result, StartIndex + 1, ACount);
end;

function TUnicodeStringHelper.Split(const Separators: array of Char
  ): TArray<string>;
var
  StartPos, I, J: Integer;
  List: array of string;
  Count: Integer;
  IsSeparator: Boolean;
begin
  Result := nil;
  List := nil;
  Count := 0;
  StartPos := 1;
  I := 1;

  // Handle empty string
  if System.Length(Self) = 0 then
    Exit;

  // Handle empty separator array - return whole string
  if System.Length(Separators) = 0 then
  begin
    SetLength(Result, 1);
    Result[0] := Self;
    Exit;
  end;

  while I <= System.Length(Self) do
  begin
    // Check if current character is a separator
    IsSeparator := False;
    for J := Low(Separators) to High(Separators) do
    begin
      if Self[I] = Separators[J] then
      begin
        IsSeparator := True;
        Break;
      end;
    end;

    if IsSeparator then
    begin
      // Add substring before separator
      Inc(Count);
      SetLength(List, Count);
      List[Count - 1] := Copy(Self, StartPos, I - StartPos);
      StartPos := I + 1;
    end;

    Inc(I);
  end;

  // Add remaining part
  Inc(Count);
  SetLength(List, Count);
  List[Count - 1] := Copy(Self, StartPos, System.Length(Self) - StartPos + 1);

  Result := List;
end;

function TUnicodeStringHelper.Substring(AStartIndex: SizeInt): string;
begin
  Result := Self.SubString(AStartIndex, Self.Length - AStartIndex);
end;

function TUnicodeStringHelper.Substring(AStartIndex: SizeInt; ALen: SizeInt
  ): string;
begin
  Result := System.Copy(Self, AStartIndex + 1, ALen);
end;

function TUnicodeStringHelper.ToInteger: Integer;
begin
  Result := StrToInt(AnsiString(Self));
end;

function TUnicodeStringHelper.ToLower: string;
begin
  Result := LowerCase(Self);
end;

function TUnicodeStringHelper.Trim: string;
begin
  Result := SysUtils.Trim(Self);
end;
{$ENDIF}

end.
