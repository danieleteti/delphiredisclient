program RedisClientTests;

{$MODE DELPHIUNICODE}

uses
  {$IFDEF UNIX}
  cthreads, cwstring,
  {$ENDIF}
  simpletestrunner, Redis.Client, Redis.NetLib.INDY,
  TestRedisValuesU, TestRedisClientU, TestRedisMQ;

var
  Runner: TTestRunner;
begin
  Runner := TTestRunner.Create(nil);
  try
    Runner.Initialize;
    Runner.Run;
  finally
    Runner.Free;
  end;
end.

