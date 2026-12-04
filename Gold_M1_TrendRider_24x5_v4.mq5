//+------------------------------------------------------------------+
//|                                 Gold_M1_TrendRider_24x5_v4.mq5    |
//|              Gold M1 Scalping Trend Buy/Sell Super Smart v4.00 - AI-History Style    |
//|  M1 ONLY | 24/5 | No Martingale | No Grid | No Hedge/Lock          |
//|  Profit >> Loss: tight SL + early cut + partials + runner trail   |
//|  Pyramid only in profit + trend strengthening                     |
//+------------------------------------------------------------------+
#property copyright "Super Smart Edition v4.00 - AI-History Style: structural SL beyond retracement + hold big trend + stacking"
#property version   "4.00"
#property strict

#include <Trade\Trade.mqh>

//--- 1. LOT & RISK : profit must be >> loss, loss is cut small & early
input group "=== 1. LOT & RISK - Profit >> Loss ==="
input bool     InpUseAutoLot        = true;     // Auto-Lot by % Risk (true = recommended)
input double   InpFixedLot          = 0.01;     // Fixed Lot (if AutoLot=false)
input double   InpRiskPercent       = 0.5;      // Risk % per Trade (0.5 = SL loss is small)
input double   InpMaxTotalRiskPct   = 2.0;      // Max Total Risk % all open positions
input double   InpMaxTotalVolume    = 0.10;     // Max Total Volume (lot) all positions
input int      InpMaxOpenPositions  = 10;        // Max Positions (pyramid layers, 6)
input double   InpPyramidLotDecay   = 0.90;     // Pyramid lot decay: layer n = lot * 0.80^n

//--- 2. TREND SCORE - Multi-Timeframe
input group "=== 2. TREND SCORE - M1 ONLY 0-100 ==="
input int      InpEmaFast           = 9;        // Fast EMA M1
input int      InpEmaMid            = 21;       // Mid EMA M1
input int      InpEmaSlow           = 55;       // Slow EMA M1
input int      InpAdxPeriod         = 14;       // ADX Period
input double   InpMinAdxTrend       = 20.0;     // Min ADX (20+ = real trend, not chop)
input int      InpRsiPeriod         = 14;       // RSI Period
input int      InpMinTrendScore     = 70;       // Min Trend Score (65 aggressive, was 70)
input int      InpScoreGap          = 15;       // Bull vs Bear gap (10 aggressive, was 15)
input int      InpAtrPeriod         = 14;       // ATR Period

//--- 3. ENTRY - Breakout + Pullback
input group "=== 3. ENTRY - Breakout + Pullback ==="
input bool     InpUseBreakout       = true;     // Allow Breakout entry (10-bar High/Low)
input bool     InpUsePullback       = true;     // Allow Pullback entry (touch EMA21, bounce)
input int      InpSwingLookback     = 10;       // Swing High/Low lookback bars
input double   InpMinVolRatio       = 1.2;      // Min Volume ratio (1.0 aggressive, was 1.2)
input bool     InpUseMacdFilter     = true;     // MACD histogram must agree
input bool     InpUseRsiFilter      = true;     // RSI must agree (no chase overbought)
input group "=== 2b. CHOP MODE - Profit > $0.50 even in chop ==="
input bool     InpUseChopMode       = false;     // Chop scalp when ADX < 20 (range mode)
input int      InpChopMinScore      = 55;       // Min Score chop (50 aggressive, was 55)
input int      InpChopScoreGap      = 10;        // Bull vs Bear gap chop (8, was 10)
input double   InpChopMinProfitUSD  = 0.50;     // Min net profit target USD per trade (chop)
input double   InpChopTpAtrMult     = 1.20;     // Chop TP (x ATR) - small, fast
input double   InpChopSlAtrMult     = 1.00;     // Chop SL (x ATR) - tight
input int      InpChopTimeStopBars  = 5;        // Chop time stop bars
input group "=== 2c. SUPER FAST - Tick Entry + Peak + Reversal ==="
input bool     InpSuperFastEntry    = true;     // Tick entry, no wait for bar close
input int      InpFastCooldownSec   = 30;        // Min seconds between fast entries
input bool     InpUsePeakTrail      = true;     // Exit at highest peak retrace (take top)
input double   InpPeakRetraceAtr    = 1.00;     // Peak retrace (0.60, was 0.30)
input double   InpPeakMinProfitUSD  = 1.50;     // Peak exit only if profit > $0.80
input bool     InpUseFastReversal   = true;     // Flip Buy<->Sell immediately on reversal
input group "=== 2d. AGGRESSIVE PRO - Beat strict filters, more scalps/day ==="
input bool     InpAggressiveMode    = false;     // Aggressive Pro ON (dynamic score + momentum entry)
input bool     InpDynamicScore      = true;     // Score drops to 60 when ADX>=25 (strong trend)
input int      InpDynamicScoreADX   = 25;       // ADX level for dynamic score drop
input int      InpDynamicMinScore   = 75;       // Dynamic min score when ADX strong
input bool     InpUseMomentumEntry  = false;     // Momentum-burst entry (no breakout needed)

//--- 4. SL / TP / PARTIALS - Lock profit early, let runner run
input group "=== 4. SL / TP / PARTIAL PROFIT ==="
input double   InpSlAtrMult         = 1.5;      // Initial SL (x ATR) - tighter than v1.20
input double   InpSlMinAtrMult      = 1.5;      // Min SL (x ATR, structure floor)
input double   InpSlMaxAtrMult      = 4.0;      // Max SL (x ATR, never wider)
input double   InpTpAtrMult         = 12.0;      // Runner TP (x ATR) - big trend target
input double   InpPartial1_R        = 3.0;      // Partial-1 at +1.5R : close 30% (let winners run)
input double   InpPartial1_Pct      = 40.0;     // Partial-1 close % (40, was 50)
input double   InpPartial2_R        = 6.0;      // Partial-2 at +3.0R : close 30% of orig
input double   InpPartial2_Pct      = 30.0;     // Partial-2 close % of original lot
input double   InpBreakevenPlusPts  = 80;       // BE + points locked
input double   InpTrailAtrMult      = 1.2;      // Chandelier Trail (x ATR from swing)

//--- 5. PYRAMID - Add only in profit, trend getting stronger
input group "=== 5. PYRAMID - Multiply Profit ==="
input double   InpPyramidStepATR    = 0.5;      // Pyramid step (0.6 aggressive, was 0.8)
input int      InpPyramidMinScore   = 70;       // Min score to add a layer
input bool     InpPyramidNeedProfit = true;     // Add ONLY if basket is in profit

//--- 6. EARLY EXIT - Cut wrong trade BEFORE full SL
input group "=== 6. EARLY EXIT - Cut Loss Early ==="
input bool     InpUseEarlyCut       = true;     // Close on opposite signal (not wait SL)
input int      InpEarlyCutScore     = 50;       // Opposite score >=60 = cut
input double   InpEarlyCutR         = -0.8;     // Early cut if R <= -0.8 and opposite score>=50
input int      InpLossCooldownMin   = 5;        // No new entry for 5 min after a losing trade
input group "=== 2e. REPORT FIX v2.31 - Let Winners Run ==="
input bool     InpReportFix         = true;     // v2.31 fixes: Partial 1.5R/3R, Peak 0.60 ATR, SL 1.2 ATR
input int      InpTimeStopBars      = 15;       // Time stop: no progress in 15 M1 bars = exit
input double   InpTimeStopMaxR      = 0.30;     // Time stop only if R < +0.30
input bool     InpCloseOnEmaFlip    = true;     // Close if close crosses EMA21 opposite

//--- 7. EXECUTION / 24-5 / PROTECTION - No Limit, No Lock
input group "=== 7. EXECUTION & 24/5 - No Limit / No Lock ==="
input int      InpMaxSpreadPoints   = 80;      // Max Spread points (120 = $1.20)
input int      InpSlippagePoints    = 30;       // Max Slippage points
input ulong    InpMagicNumber       = 20260101; // Magic Number (keep same as v1.20)
input string   InpTradeComment      = "GoldM1v2";
input bool     InpTradeMonToFri     = true;     // Trade Mon-Fri only (24/5, no weekend)
input bool     InpFridayFlatten     = false;    // Close all Fri 22:00 server (false=run 24/5)
input double   InpEquityGuardPct    = 0.0;      // Daily equity guard % (0 = OFF, no limit)
input double   InpMinAtr            = 0.25;     // Min ATR $ to trade (avoid dead market)
input double   InpMaxAtr            = 4.00;     // Max ATR $ to trade (avoid spike/news)
input bool     InpAllowAnySymbolTest= false;
input group "=== 8. STRICT v2.33 - Trend Strength (know real trend) ==="
input int      InpMinTrendStrength  = 60;       // Min Trend Strength 0-100 to enter (70=strong)
input int      InpMaxTradesPerDay   = 20;       // Max trades per day (cuts 846/month overtrading)
input bool     InpRequireAdxRising  = true;     // ADX must be rising (trend strengthening)
input bool     InpRequireEmaAlign   = true;
input group "=== 9. v2.34 SL-LEAK FIX - H1 filter + closed-bar entry ==="
input bool     InpUseClosedBarEntry = true;      // Entry only on closed M1 bar confirmation (no tick-chase)
input int      InpH1FilterMode      = 1;         // H1 filter: 0=off, 1=block opposite H1, 2=require H1 agreement
input double   InpMinH1Adx          = 20.0;      // Min H1 ADX for H1 trend agreement
input int      InpEarlyCutOppScore  = 45;
input double   InpEarlyCutGraceMin  = 2.0;       // v2.38: no price-only cut before 2 min (spread noise)
input double   InpEarlyCutGraceR    = -0.5;
input group "=== 10. V3 FINAL - 15-Candle Pillar + Smart Trail + Stacking ==="
input int      InpPillarLookback    = 15;       // Trend Pillar: last 15 closed M1 candles
input int      InpMinPillarScore    = 70;       // Min Pillar Score 0-100 to enter
input double   InpMaxDailyLossUSD   = 10.0;      // Stop trading today if day P/L <= -$5 (loss never > profit)
input double   InpTrailStep1_R      = 1.0;      // Trail step: at +1R lock +0.5R
input double   InpTrailStep2_R      = 2.0;      // Trail step: at +2R lock +1.0R
input double   InpTrailStep3_R      = 3.0;      // Trail step: at +3R lock +2.0R
input double   InpTrailStep4_R      = 4.0;
input group "=== 11. V4 AI-HISTORY - Structural SL + Hold Big Trend ==="
input bool     InpUseMomentumCandle = true;      // Entry candle must be strong: body >=0.6 ATR, close near high/low
input double   InpMinBodyAtr        = 0.6;       // Min body size in ATR for entry candle
input double   InpTrailStep5_R      = 6.0;       // Trail step: at +6R lock +4.0R
input double   InpTrailStep6_R      = 8.0;       // Trail step: at +8R lock +6.0R      // Trail step: at +4R lock +3.0R      // v2.38: after grace, cut if R <= -0.5 (no opposite needed)        // Opposite score >=45 already cuts at -0.3R     // EMA9>21>55 (buy) or 9<21<55 (sell), price beyond EMA9    // true only for non-gold test

//--- Globals
CTrade trade;
int hEmaF=INVALID_HANDLE, hEmaM=INVALID_HANDLE, hEmaS=INVALID_HANDLE;
int hEmaF_H1=INVALID_HANDLE, hEmaM_H1=INVALID_HANDLE, hAdx_H1=INVALID_HANDLE; // v2.34 H1 trend filter
int hAdx=INVALID_HANDLE, hAtr=INVALID_HANDLE, hRsi=INVALID_HANDLE, hMacd=INVALID_HANDLE;
// M1 ONLY v2.10: no M5/M15/H1 handles - score uses M1 only, Super Fast.
datetime lastBarTime=0;
datetime lastFastTradeTime=0;
double g_peak[64];
string lastStatus="Initializing v4.00...";
int g_bullStrength=0;
bool g_h1DataOK=false;
int g_bullPillar=0;
int g_bearPillar=0; // v3.00: 15-candle pillar scores // v2.35: false if H1 buffers unavailable - filter must not block then
int g_bearStrength=0;
double dayStartBalance=0.0;
datetime dayStartDate=0;

// Partial tracking: ticket -> stage (0 none, 1 partial1 done, 2 partial2 done)
ulong  g_tickets[64];
int    g_stage[64];
double g_origLot[64];
double g_slDist[64];
int    g_trackCount=0;

bool IsGoldSymbol(string sym)
{
   if(InpAllowAnySymbolTest) return true;
   string u=sym; StringToUpper(u);
   return (StringFind(u,"XAU")>=0 || StringFind(u,"GOLD")>=0 || StringFind(u,"GC")>=0);
}
void ConfigureFillingMode()
{
   uint f=(uint)SymbolInfoInteger(_Symbol,SYMBOL_FILLING_MODE);
   if((f & SYMBOL_FILLING_FOK)==SYMBOL_FILLING_FOK) trade.SetTypeFilling(ORDER_FILLING_FOK);
   else if((f & SYMBOL_FILLING_IOC)==SYMBOL_FILLING_IOC) trade.SetTypeFilling(ORDER_FILLING_IOC);
   else trade.SetTypeFilling(ORDER_FILLING_RETURN);
}
double NormalizeLot(double raw)
{
   double mn=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double mx=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   double st=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   if(st<=0) st=0.01;
   double lot=MathFloor(raw/st)*st;
   lot=MathMax(mn,MathMin(mx,lot));
   return NormalizeDouble(lot,2);
}
double CalcLot(double slDist, int layer)
{
   double baseLot;
   if(!InpUseAutoLot || slDist<=0) baseLot=InpFixedLot;
   else
   {
      double bal=AccountInfoDouble(ACCOUNT_BALANCE);
      double riskMoney=bal*(InpRiskPercent/100.0);
      double ts=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
      double tv=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE);
      if(ts<=0 || tv<=0) baseLot=InpFixedLot;
      else
      {
         double lossPerLot=(slDist/ts)*tv;
         baseLot=(lossPerLot>0)? riskMoney/lossPerLot : InpFixedLot;
      }
   }
   // Pyramid decay: later layers smaller, so one reversal cannot wipe the basket
   double lot=baseLot*MathPow(InpPyramidLotDecay,layer);
   return NormalizeLot(lot);
}
//--- Partial-stage tracking
int FindTrack(ulong ticket){ for(int i=0;i<g_trackCount;i++) if(g_tickets[i]==ticket) return i; return -1; }
void RegisterTrack(ulong ticket,double lot,double slDist)
{
   int idx=FindTrack(ticket);
   if(idx>=0){ g_origLot[idx]=lot; g_slDist[idx]=slDist; return; }
   if(g_trackCount>=64) return;
   g_tickets[g_trackCount]=ticket; g_stage[g_trackCount]=0; g_peak[g_trackCount]=0;
   g_origLot[g_trackCount]=lot; g_slDist[g_trackCount]=slDist; g_trackCount++;
}
int GetStage(ulong ticket){ int i=FindTrack(ticket); return (i>=0)? g_stage[i]:0; }
void SetStage(ulong ticket,int s){ int i=FindTrack(ticket); if(i>=0) g_stage[i]=s; }
double GetOrigLot(ulong ticket){ int i=FindTrack(ticket); return (i>=0)? g_origLot[i]:0; }
double GetSLDist(ulong ticket){ int i=FindTrack(ticket); return (i>=0)? g_slDist[i]:0; }
double GetPeak(ulong ticket){ int i=FindTrack(ticket); return (i>=0)? g_peak[i]:0; }
void SetPeak(ulong ticket,double v){ int i=FindTrack(ticket); if(i>=0) g_peak[i]=v; }
double MinProfitDist(double lot)
{
   // Price distance needed so that ONE trade nets > InpChopMinProfitUSD after spread.
   // profit = lot * (dist/tickSize) * tickValue  =>  dist = USD * tickSize / (lot*tickValue)
   double ts=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   double tv=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE);
   if(ts<=0 || tv<=0 || lot<=0) return 0.60;
   double need=InpChopMinProfitUSD*ts/(lot*tv);
   double spreadDist=(double)SymbolInfoInteger(_Symbol,SYMBOL_SPREAD)*_Point;
   return need+spreadDist+10*_Point;
}
void SyncTracks()
{
   // Remove tickets no longer open
   for(int i=g_trackCount-1;i>=0;i--)
   {
      if(!PositionSelectByTicket(g_tickets[i]))
      {
         for(int j=i;j<g_trackCount-1;j++){ g_tickets[j]=g_tickets[j+1]; g_stage[j]=g_stage[j+1]; g_origLot[j]=g_origLot[j+1]; g_slDist[j]=g_slDist[j+1]; g_peak[j]=g_peak[j+1]; }
         g_trackCount--;
      }
   }
}

//+------------------------------------------------------------------+
//| Count positions, profit, last entry, total volume / risk         |
//+------------------------------------------------------------------+
int CountPos(ENUM_POSITION_TYPE ft,bool useFilter,double &lastEntry,double &netProfit,double &totVol)
{
   int c=0; lastEntry=0; netProfit=0; totVol=0; datetime latest=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC)!=(long)InpMagicNumber) continue;
      ENUM_POSITION_TYPE pt=(ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      if(useFilter && pt!=ft) continue;
      c++; netProfit+=PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP);
      totVol+=PositionGetDouble(POSITION_VOLUME);
      datetime ot=(datetime)PositionGetInteger(POSITION_TIME);
      if(ot>=latest){ latest=ot; lastEntry=PositionGetDouble(POSITION_PRICE_OPEN); }
   }
   return c;
}
double TotalRiskPct(double atr)
{
   // Approx current risk if all SLs hit: sum(volume * SLdist * tickValue/tickSize)/balance
   double bal=AccountInfoDouble(ACCOUNT_BALANCE); if(bal<=0) return 0;
   double ts=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   double tv=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE);
   if(ts<=0||tv<=0) return 0;
   double riskMoney=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC)!=(long)InpMagicNumber) continue;
      double sd=GetSLDist(tk); if(sd<=0) sd=atr*InpSlAtrMult;
      riskMoney+=PositionGetDouble(POSITION_VOLUME)*(sd/ts)*tv;
   }
   return riskMoney/bal*100.0;
}
void CloseOpposite(ENUM_POSITION_TYPE opp)
{
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC)!=(long)InpMagicNumber) continue;
      if((ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE)==opp)
         if(!trade.PositionClose(tk)) Print("Close opposite failed #",tk," ",trade.ResultRetcode());
   }
}
void CloseAllManaged(string reason)
{
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC)!=(long)InpMagicNumber) continue;
      trade.PositionClose(tk);
   }
   Print("CloseAll: ",reason);
}
bool GetBuf(int h,int buf,int cnt,double &arr[])
{
   ArraySetAsSeries(arr,true);
   return (CopyBuffer(h,buf,0,cnt,arr)>=cnt);
}
double SwingHigh(int lookback,int shift)
{
   double hi=-DBL_MAX;
   for(int i=shift;i<shift+lookback;i++){ double h=iHigh(_Symbol,PERIOD_M1,i); if(h>hi) hi=h; }
   return hi;
}
double SwingLow(int lookback,int shift)
{
   double lo=DBL_MAX;
   for(int i=shift;i<shift+lookback;i++){ double l=iLow(_Symbol,PERIOD_M1,i); if(l<lo) lo=l; }
   return lo;
}
//+------------------------------------------------------------------+
//| Trend Score 0-100 : M1 ONLY                                      |
//| EMA ribbon 35 + ADX/DI 25 + RSI 15 + MACD 15 + Volume 10 = 100    |
//| No M5/M15/H1 - Super Fast, no waiting for higher TF to agree.    |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| v2.33 Trend Strength 0-100 - know REAL trend strength            |
//| ADX 35 + DI gap 20 + EMA alignment 25 + Momentum 20 = 100       |
//| Weak <50, Medium 50-69, Strong 70-84, Very Strong >=85           |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| v3.00 Trend Pillar - last 15 closed M1 candles, 0-100            |
//| Up candles 25 + HH/HL structure 25 + Range position 20 +        |
//| EMA slope 15 + Close momentum 15 = 100. Bull and bear scored    |
//| separately; enter only if pillar direction is clear (>=70).      |
//+------------------------------------------------------------------+
int PillarScore(bool isBull)
{
   int up=0,dn=0;
   double hi15=-DBL_MAX,lo15=DBL_MAX;
   for(int i=1;i<=InpPillarLookback;i++)
   {
      double o=iOpen(_Symbol,PERIOD_M1,i), c=iClose(_Symbol,PERIOD_M1,i);
      double h=iHigh(_Symbol,PERIOD_M1,i), l=iLow(_Symbol,PERIOD_M1,i);
      if(c>o) up++; else if(c<o) dn++;
      if(h>hi15) hi15=h; if(l<lo15) lo15=l;
   }
   double c1=iClose(_Symbol,PERIOD_M1,1), o1=iOpen(_Symbol,PERIOD_M1,1);
   double c15=iClose(_Symbol,PERIOD_M1,InpPillarLookback);
   double range=hi15-lo15; if(range<=0) return 0;
   double pos=(c1-lo15)/range; // 0=bottom of 15-bar range, 1=top
   int s=0;
   if(isBull)
   {
      if(up>=12) s+=25; else if(up>=10) s+=20; else if(up>=9) s+=12;
      // HH/HL: recent highs/lows above older ones
      double hiRecent=MathMax(iHigh(_Symbol,PERIOD_M1,1),iHigh(_Symbol,PERIOD_M1,2));
      double hiOld=MathMax(iHigh(_Symbol,PERIOD_M1,InpPillarLookback-4),iHigh(_Symbol,PERIOD_M1,InpPillarLookback-3));
      double loRecent=MathMin(iLow(_Symbol,PERIOD_M1,1),iLow(_Symbol,PERIOD_M1,2));
      double loOld=MathMin(iLow(_Symbol,PERIOD_M1,InpPillarLookback-4),iLow(_Symbol,PERIOD_M1,InpPillarLookback-3));
      if(hiRecent>hiOld && loRecent>loOld) s+=25; else if(hiRecent>=hiOld || loRecent>=loOld) s+=12;
      if(pos>=0.75) s+=20; else if(pos>=0.60) s+=12; else if(pos>=0.50) s+=5;
      if(c1>c15) s+=15; else if(c1>=c15) s+=7;
      if(o1<c1) s+=15; else s+=5; // last closed candle bullish (counted in momentum, capped below)
      if(s>100) s=100;
   }
   else
   {
      if(dn>=12) s+=25; else if(dn>=10) s+=20; else if(dn>=9) s+=12;
      double hiRecent=MathMax(iHigh(_Symbol,PERIOD_M1,1),iHigh(_Symbol,PERIOD_M1,2));
      double hiOld=MathMax(iHigh(_Symbol,PERIOD_M1,InpPillarLookback-4),iHigh(_Symbol,PERIOD_M1,InpPillarLookback-3));
      double loRecent=MathMin(iLow(_Symbol,PERIOD_M1,1),iLow(_Symbol,PERIOD_M1,2));
      double loOld=MathMin(iLow(_Symbol,PERIOD_M1,InpPillarLookback-4),iLow(_Symbol,PERIOD_M1,InpPillarLookback-3));
      if(hiRecent<hiOld && loRecent<loOld) s+=25; else if(hiRecent<=hiOld || loRecent<=loOld) s+=12;
      if(pos<=0.25) s+=20; else if(pos<=0.40) s+=12; else if(pos<=0.50) s+=5;
      if(c1<c15) s+=15; else if(c1<=c15) s+=7;
      if(o1>c1) s+=15; else s+=5;
      if(s>100) s=100;
   }
   return s;
}
int TrendStrength(bool isBull,double adx,double adxPrev,double diPlus,double diMinus,
                  double eF,double eM,double eS,double price,double macdHist,double rsi,double volRatio)
{
   int s=0;
   if(adx>=35) s+=35; else if(adx>=30) s+=30; else if(adx>=25) s+=22; else if(adx>=20) s+=12;
   if(adx>=adxPrev) s+=5; // trend strengthening, not weakening
   double gap=MathAbs(diPlus-diMinus);
   if(gap>=15) s+=20; else if(gap>=10) s+=15; else if(gap>=7) s+=8;
   if(isBull)
   {
      if(eF>eM && eM>eS && price>eF) s+=25;
      else if(eF>eM && price>eM) s+=12;
      if(macdHist>0 && rsi>55 && rsi<75 && volRatio>=1.2) s+=15;
      else if(macdHist>0 && rsi>50) s+=7;
   }
   else
   {
      if(eF<eM && eM<eS && price<eF) s+=25;
      else if(eF<eM && price<eM) s+=12;
      if(macdHist<0 && rsi<45 && rsi>25 && volRatio>=1.2) s+=15;
      else if(macdHist<0 && rsi<50) s+=7;
   }
   return s;
}
int CountTodayTrades()
{
   MqlDateTime dt; TimeToStruct(TimeCurrent(),dt); dt.hour=0; dt.min=0; dt.sec=0;
   datetime from=StructToTime(dt);
   if(!HistorySelect(from,TimeCurrent())) return 0;
   int n=0;
   for(int i=0;i<HistoryDealsTotal();i++)
   {
      ulong tk=HistoryDealGetTicket(i); if(tk==0) continue;
      if(HistoryDealGetString(tk,DEAL_SYMBOL)!=_Symbol) continue;
      if(HistoryDealGetInteger(tk,DEAL_MAGIC)!=(long)InpMagicNumber) continue;
      if(HistoryDealGetInteger(tk,DEAL_ENTRY)==DEAL_ENTRY_OUT) n++;
   }
   return n;
}
void CalcTrendScore(int &bull,int &bear,
   double e9,double e21,double e55,
   double adx,double pDI,double mDI,double rsi,double macdHist,double macdMain,
   double volRatio,double liveClose,double liveOpen)
{
   bull=0; bear=0;
   // EMA ribbon M1 35
   if(e9>e21 && e21>e55) bull+=35; else if(e9<e21 && e21<e55) bear+=35;
   else if(e9>e21) bull+=15; else if(e9<e21) bear+=15;
   else if(e21>e55) bull+=8; else if(e21<e55) bear+=8;
   // ADX + DI 25 - ADX>=20 is the trend gate
   if(adx>=20.0){ if(pDI>mDI) bull+=25; else bear+=25; }
   else if(adx>=15.0){ if(pDI>mDI) bull+=12; else bear+=12; }
   else if(adx>=10.0){ if(pDI>mDI) bull+=5; else bear+=5; }
   // RSI 15
   if(rsi>55 && rsi<75) bull+=15; else if(rsi>=50 && rsi<=55) bull+=8; else if(rsi>75) bull+=3;
   if(rsi<45 && rsi>25) bear+=15; else if(rsi>=45 && rsi<50) bear+=8; else if(rsi<25) bear+=3;
   // MACD 15: histogram 10 + main above/below zero 5
   if(macdHist>0) bull+=10; else if(macdHist<0) bear+=10;
   if(macdMain>0) bull+=5; else if(macdMain<0) bear+=5;
   // Volume 10: rewards the side of the live candle when volume spikes
   if(volRatio>=1.5){ if(liveClose>=liveOpen) bull+=10; else bear+=10; }
   else if(volRatio>=1.2){ if(liveClose>=liveOpen) bull+=6; else bear+=6; }
}
//+------------------------------------------------------------------+
//| Dashboard v2                                                     |
//+------------------------------------------------------------------+
void UpdateDashboard(int bull,int bear,double adx,double pDI,double mDI,double atr,int openCount,double floatingPL,double dayPL,int wins,int losses)
{
   long sp=SymbolInfoInteger(_Symbol,SYMBOL_SPREAD);
   bool algo=(bool)TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) && (bool)MQLInfoInteger(MQL_TRADE_ALLOWED);
   string dir=(bull>bear)? "BULL" : (bear>bull? "BEAR":"FLAT");
   string msg=StringFormat(
      "=== GOLD M1 TREND RIDER v4.00 SUPER SMART ===\n"
      "Symbol: %s | TF: M1 ONLY | 24/5 | Algo: %s | No Martingale/Grid/Hedge\n"
      "Spread: %d pts (Max %d) | ATR: %.2f | ADX: %.1f (+DI %.1f / -DI %.1f)\n"
      "TrendScore BULL %d / BEAR %d | Direction: %s | MinScore %d\n"
      "Open: %d / %d | Floating: $%.2f | Today P/L: $%.2f | Wins %d / Losses %d\n"
      "Status: %s",
      _Symbol, algo?"ENABLED":"DISABLED", sp, InpMaxSpreadPoints, atr, adx, pDI, mDI,
      bull, bear, dir, InpMinTrendScore,
      openCount, InpMaxOpenPositions, floatingPL, dayPL, wins, losses, lastStatus);
   Comment(msg);
}
void GetTodayStats(double &dayPL,int &wins,int &losses)
{
   dayPL=0; wins=0; losses=0;
   MqlDateTime dt; TimeToStruct(TimeCurrent(),dt); dt.hour=0; dt.min=0; dt.sec=0;
   datetime from=StructToTime(dt);
   if(!HistorySelect(from,TimeCurrent())) return;
   for(int i=HistoryDealsTotal()-1;i>=0;i--)
   {
      ulong tk=HistoryDealGetTicket(i); if(tk==0) continue;
      if(HistoryDealGetString(tk,DEAL_SYMBOL)!=_Symbol) continue;
      if(HistoryDealGetInteger(tk,DEAL_MAGIC)!=(long)InpMagicNumber) continue;
      if(HistoryDealGetInteger(tk,DEAL_ENTRY)!=DEAL_ENTRY_OUT) continue;
      double p=HistoryDealGetDouble(tk,DEAL_PROFIT)+HistoryDealGetDouble(tk,DEAL_SWAP)+HistoryDealGetDouble(tk,DEAL_COMMISSION);
      dayPL+=p; if(p>0) wins++; else if(p<0) losses++;
   }
}
//+------------------------------------------------------------------+
//| Last losing deal time (today, this magic) - loss cooldown        |
//+------------------------------------------------------------------+
datetime GetLastLossTime()
{
   datetime lastLoss=0;
   MqlDateTime dt; TimeToStruct(TimeCurrent(),dt); dt.hour=0; dt.min=0; dt.sec=0;
   datetime from=StructToTime(dt);
   if(!HistorySelect(from,TimeCurrent())) return 0;
   for(int i=HistoryDealsTotal()-1;i>=0;i--)
   {
      ulong tk=HistoryDealGetTicket(i); if(tk==0) continue;
      if(HistoryDealGetString(tk,DEAL_SYMBOL)!=_Symbol) continue;
      if(HistoryDealGetInteger(tk,DEAL_MAGIC)!=(long)InpMagicNumber) continue;
      if(HistoryDealGetInteger(tk,DEAL_ENTRY)!=DEAL_ENTRY_OUT) continue;
      double pr=HistoryDealGetDouble(tk,DEAL_PROFIT)+HistoryDealGetDouble(tk,DEAL_SWAP)+HistoryDealGetDouble(tk,DEAL_COMMISSION);
      if(pr<0){ lastLoss=(datetime)HistoryDealGetInteger(tk,DEAL_TIME); break; }
   }
   return lastLoss;
}
//+------------------------------------------------------------------+
//| OnInit / OnDeinit / OnTimer                                      |
//+------------------------------------------------------------------+
int OnInit()
{
   if(!IsGoldSymbol(_Symbol)){ Alert("ERROR: Gold only! Current: ",_Symbol); return(INIT_PARAMETERS_INCORRECT); }
   // v2.32 Tester fix: all indicators/trades use PERIOD_M1 explicitly, so chart
   // period does not matter for logic. In Strategy Tester ChartSetSymbolPeriod
   // is not allowed and used to return INIT_PARAMETERS_INCORRECT, stopping
   // the test instantly. Now: in Tester just warn and continue; live, try
   // to switch once, but never fail OnInit for period alone.
   if(_Period!=PERIOD_M1)
   {
      if((bool)MQLInfoInteger(MQL_TESTER))
      {
         Print("Tester: chart period is not M1, but EA uses M1 indicators explicitly - continuing.");
      }
      else
      {
         Print("Switching chart timeframe to M1 automatically...");
         if(!ChartSetSymbolPeriod(0,_Symbol,PERIOD_M1))
            Print("WARNING: Could not switch chart to M1 - EA still uses M1 indicators, continuing.");
      }
   }
   trade.SetExpertMagicNumber(InpMagicNumber);
   trade.SetDeviationInPoints(InpSlippagePoints);
   ConfigureFillingMode();
   trade.LogLevel(LOG_LEVEL_ERRORS);
   hEmaF=iMA(_Symbol,PERIOD_M1,InpEmaFast,0,MODE_EMA,PRICE_CLOSE);
   hEmaM=iMA(_Symbol,PERIOD_M1,InpEmaMid,0,MODE_EMA,PRICE_CLOSE);
   hEmaS=iMA(_Symbol,PERIOD_M1,InpEmaSlow,0,MODE_EMA,PRICE_CLOSE);
   hAdx=iADX(_Symbol,PERIOD_M1,InpAdxPeriod);
   hAtr=iATR(_Symbol,PERIOD_M1,InpAtrPeriod);
   hRsi=iRSI(_Symbol,PERIOD_M1,InpRsiPeriod,PRICE_CLOSE);
   hMacd=iMACD(_Symbol,PERIOD_M1,12,26,9,PRICE_CLOSE);
   hEmaF_H1=iMA(_Symbol,PERIOD_H1,InpEmaFast,0,MODE_EMA,PRICE_CLOSE);
   hEmaM_H1=iMA(_Symbol,PERIOD_H1,InpEmaMid,0,MODE_EMA,PRICE_CLOSE);
   hAdx_H1=iADX(_Symbol,PERIOD_H1,InpAdxPeriod);
   int hs[10]={hEmaF,hEmaM,hEmaS,hAdx,hAtr,hRsi,hMacd,hEmaF_H1,hEmaM_H1,hAdx_H1};
   for(int i=0;i<10;i++) if(hs[i]==INVALID_HANDLE){ Print("Handle failed, err ",GetLastError()); return(INIT_FAILED); }
   EventSetTimer(1);
   dayStartBalance=AccountInfoDouble(ACCOUNT_BALANCE);
   dayStartDate=TimeCurrent();
   lastStatus="Ready v4.00 - waiting M1";
   UpdateDashboard(0,0,0,0,0,0,0,0,0,0,0);
   Print("Gold_M1_TrendRider v4.00 initialized on ",_Symbol," M1.");
   return(INIT_SUCCEEDED);
}
void OnDeinit(const int reason)
{
   EventKillTimer();
   int hs[10]={hEmaF,hEmaM,hEmaS,hAdx,hAtr,hRsi,hMacd,hEmaF_H1,hEmaM_H1,hAdx_H1};
   for(int i=0;i<10;i++) if(hs[i]!=INVALID_HANDLE) IndicatorRelease(hs[i]);
   Comment("");
}
void OnTimer(){ /* dashboard refreshed in OnTick; timer keeps chart alive */ }

//+------------------------------------------------------------------+
//| Register newest position after a fill (ticket = position ticket) |
//+------------------------------------------------------------------+
void RegisterNewest(double lot,double slDist)
{
   ulong best=0; datetime latest=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC)!=(long)InpMagicNumber) continue;
      if(FindTrack(tk)>=0) continue;
      datetime ot=(datetime)PositionGetInteger(POSITION_TIME);
      if(ot>=latest){ latest=ot; best=tk; }
   }
   if(best>0) RegisterTrack(best,lot,slDist);
}
//+------------------------------------------------------------------+
//| Manage: Partials + BE + Chandelier Trail + Early Cut + Time Stop |
//+------------------------------------------------------------------+
void ManageOpenPositions(double atr,int bull,int bear,double ema21,double closePrice)
{
   if(atr<=0) return;
   SyncTracks();
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   long stopsPts=SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL);
   long freezePts=SymbolInfoInteger(_Symbol,SYMBOL_TRADE_FREEZE_LEVEL);
   double minDist=(MathMax(stopsPts,freezePts)+10)*_Point;
   double trailDist=atr*InpTrailAtrMult;
   double swHigh=SwingHigh(10,1);
   double swLow=SwingLow(10,1);

   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      if(PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
      if(PositionGetInteger(POSITION_MAGIC)!=(long)InpMagicNumber) continue;
      ENUM_POSITION_TYPE pt=(ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      double openPrice=PositionGetDouble(POSITION_PRICE_OPEN);
      double curSL=PositionGetDouble(POSITION_SL);
      double curTP=PositionGetDouble(POSITION_TP);
      double curVol=PositionGetDouble(POSITION_VOLUME);
      double slDist=GetSLDist(tk); if(slDist<=0) slDist=atr*InpSlAtrMult;
      double origLot=GetOrigLot(tk); if(origLot<=0) origLot=curVol;
      int stage=GetStage(tk);
      datetime ot=(datetime)PositionGetInteger(POSITION_TIME);
      double ageBars=(TimeCurrent()-ot)/60.0;

      //--- Early cut: opposite trend is now stronger - do NOT wait for SL
      if(InpUseEarlyCut)
      {
         bool cut=false;
         if(pt==POSITION_TYPE_BUY && bear>=InpEarlyCutScore && bear>bull) cut=true;
         if(pt==POSITION_TYPE_SELL && bull>=InpEarlyCutScore && bull>bear) cut=true;
         if(InpCloseOnEmaFlip)
         {
            if(pt==POSITION_TYPE_BUY && closePrice<ema21 && bear>=60) cut=true;
            if(pt==POSITION_TYPE_SELL && closePrice>ema21 && bull>=60) cut=true;
         }
         // v2.38: v2.37 unconditional -0.3R cut FAILED in Nov test (13/13 lost in
         // 0-18 sec) because spread alone puts R at about -0.3 at entry. Never cut
         // on price alone in the first minutes. Two rules now:
         // (a) opposite score confirms reversal: cut at -0.8R, any age;
         // (b) time-confirmed loser: after 2-min grace, cut at -0.5R even without
         //     opposite confirmation - the trade had time to work and did not.
         {
            double pd0=(pt==POSITION_TYPE_BUY)? (SymbolInfoDouble(_Symbol,SYMBOL_BID)-openPrice) : (openPrice-SymbolInfoDouble(_Symbol,SYMBOL_ASK));
            double sd0=GetSLDist(tk); if(sd0<=0) sd0=atr*InpSlAtrMult;
            double r0=pd0/sd0;
            if(r0<=InpEarlyCutR)
            {
               if(pt==POSITION_TYPE_BUY && bear>=InpEarlyCutOppScore) cut=true;
               if(pt==POSITION_TYPE_SELL && bull>=InpEarlyCutOppScore) cut=true;
            }
            // v4.00: NO grace price-cut - a retracement to -0.5R is normal, SL sits
            // beyond the retracement zone. Cut only if opposite trend confirms (above).
         }
         if(cut)
         {
            Print("EarlyCut #",tk," bull=",bull," bear=",bear);
            if(trade.PositionClose(tk)) continue;
         }
      }
      //--- Peak Trail: take profit at the highest peak. Track peak, exit on retrace.
      if(InpUsePeakTrail)
      {
         double pk=GetPeak(tk);
         double livePrice=(pt==POSITION_TYPE_BUY)? bid : ask;
         if(pk==0) pk=openPrice;
         if(pt==POSITION_TYPE_BUY && livePrice>pk){ pk=livePrice; SetPeak(tk,pk); }
         if(pt==POSITION_TYPE_SELL && livePrice<pk){ pk=livePrice; SetPeak(tk,pk); }
         double profitUSD=PositionGetDouble(POSITION_PROFIT);
         double retrace=(pt==POSITION_TYPE_BUY)? (pk-bid) : (ask-pk);
         if(profitUSD>=InpPeakMinProfitUSD && retrace>=atr*((pt==POSITION_TYPE_BUY && g_bullStrength>=85) || (pt==POSITION_TYPE_SELL && g_bearStrength>=85) ? InpPeakRetraceAtr : 0.60)) // v2.33: very strong trend = wider trail, chase profit longer
         {
            Print("PeakTrail exit #",tk," peak=",pk," profit $",profitUSD);
            if(trade.PositionClose(tk)) continue;
         }
      }
      //--- Time stop: dead trade, exit near BE / small loss, free margin for next trend
      if(ageBars>=InpTimeStopBars)
      {
         double pd=(pt==POSITION_TYPE_BUY)? (bid-openPrice) : (openPrice-ask);
         double r=pd/slDist;
         if(r<InpTimeStopMaxR && r>-0.9)
         {
            Print("TimeStop #",tk," R=",DoubleToString(r,2));
            if(trade.PositionClose(tk)) continue;
         }
      }

      if(pt==POSITION_TYPE_BUY)
      {
         double profitDist=bid-openPrice;
         double R=profitDist/slDist;
         // Partial 1: +1.0R close 50%, SL -> BE+
         if(stage==0 && R>=InpPartial1_R)
         {
            double vol=NormalizeLot(origLot*InpPartial1_Pct/100.0);
            vol=MathMin(vol,curVol-SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN));
            if(vol>=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN))
            {
               if(trade.PositionClosePartial(tk,vol)){ SetStage(tk,1); stage=1; curVol-=vol; Print("Partial1 BUY #",tk," +1R closed ",vol); }
            }
            else { SetStage(tk,1); stage=1; }
         }
         // Partial 2: +2.0R close 30% of original
         if(stage==1 && R>=InpPartial2_R)
         {
            double vol=NormalizeLot(origLot*InpPartial2_Pct/100.0);
            vol=MathMin(vol,curVol-SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN));
            if(vol>=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN))
            {
               if(trade.PositionClosePartial(tk,vol)){ SetStage(tk,2); stage=2; curVol-=vol; Print("Partial2 BUY #",tk," +2R closed ",vol); }
            }
            else { SetStage(tk,2); stage=2; }
         }
         // v3.00 SMART TRAIL (stepped, locks profit as R grows - loss becomes impossible):
         // +1R -> lock +0.5R | +2R -> lock +1.0R | +3R -> lock +2.0R | +4R -> lock +3.0R
         double newSL=curSL;
         {
            double lockR=0;
            if(R>=InpTrailStep6_R) lockR=6.0;
            else if(R>=InpTrailStep5_R) lockR=4.0;
            else if(R>=InpTrailStep4_R) lockR=3.0;
            else if(R>=InpTrailStep3_R) lockR=2.0;
            else if(R>=InpTrailStep2_R) lockR=1.0;
            else if(R>=InpTrailStep1_R) lockR=0.5;
            if(lockR>0)
            {
               double lockSL=NormalizeDouble(openPrice+slDist*lockR,_Digits);
               if(lockSL<=bid-minDist && (curSL==0 || lockSL>curSL)) newSL=lockSL;
            }
         }
         if(stage>=1 && R>=1.0)
         {
            double trailSL=NormalizeDouble(swHigh-trailDist,_Digits);
            if(trailSL<=bid-minDist && trailSL>newSL) newSL=trailSL;
            // Also lock at +1R once partial2 done
            if(stage>=2)
            {
               double lockSL=NormalizeDouble(openPrice+slDist*1.0,_Digits);
               if(lockSL>newSL && lockSL<=bid-minDist) newSL=lockSL;
            }
         }
         if((curSL==0 && newSL>0) || (newSL>curSL+25*_Point))
            if(!trade.PositionModify(tk,newSL,curTP)) Print("Modify BUY failed #",tk," ",trade.ResultRetcode());
      }
      else // SELL
      {
         double profitDist=openPrice-ask;
         double R=profitDist/slDist;
         if(stage==0 && R>=InpPartial1_R)
         {
            double vol=NormalizeLot(origLot*InpPartial1_Pct/100.0);
            vol=MathMin(vol,curVol-SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN));
            if(vol>=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN))
            {
               if(trade.PositionClosePartial(tk,vol)){ SetStage(tk,1); stage=1; curVol-=vol; Print("Partial1 SELL #",tk," +1R closed ",vol); }
            }
            else { SetStage(tk,1); stage=1; }
         }
         if(stage==1 && R>=InpPartial2_R)
         {
            double vol=NormalizeLot(origLot*InpPartial2_Pct/100.0);
            vol=MathMin(vol,curVol-SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN));
            if(vol>=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN))
            {
               if(trade.PositionClosePartial(tk,vol)){ SetStage(tk,2); stage=2; curVol-=vol; Print("Partial2 SELL #",tk," +2R closed ",vol); }
            }
            else { SetStage(tk,2); stage=2; }
         }
         double newSL=curSL;
         {
            double lockR=0;
            if(R>=InpTrailStep6_R) lockR=6.0;
            else if(R>=InpTrailStep5_R) lockR=4.0;
            else if(R>=InpTrailStep4_R) lockR=3.0;
            else if(R>=InpTrailStep3_R) lockR=2.0;
            else if(R>=InpTrailStep2_R) lockR=1.0;
            else if(R>=InpTrailStep1_R) lockR=0.5;
            if(lockR>0)
            {
               double lockSL=NormalizeDouble(openPrice-slDist*lockR,_Digits);
               if(lockSL>=ask+minDist && (curSL==0 || lockSL<curSL)) newSL=lockSL;
            }
         }
         if(stage>=1 && R>=1.0)
         {
            double trailSL=NormalizeDouble(swLow+trailDist,_Digits);
            if(trailSL>=ask+minDist && (newSL==0 || trailSL<newSL)) newSL=trailSL;
            if(stage>=2)
            {
               double lockSL=NormalizeDouble(openPrice-slDist*1.0,_Digits);
               if((newSL==0 || lockSL<newSL) && lockSL>=ask+minDist) newSL=lockSL;
            }
         }
         if((curSL==0 && newSL>0) || (newSL>0 && newSL<curSL-25*_Point))
            if(!trade.PositionModify(tk,newSL,curTP)) Print("Modify SELL failed #",tk," ",trade.ResultRetcode());
      }
   }
}
//+------------------------------------------------------------------+
//| OnTick - Super Fast tick entry + Chop $0.50+ + Fast Reversal       |
//| Manage every tick. Entry every tick if SuperFast, else new bar.   |
//+------------------------------------------------------------------+
void OnTick()
{
   if(BarsCalculated(hEmaF)<60 || BarsCalculated(hEmaS)<60 || BarsCalculated(hAdx)<30 || BarsCalculated(hAtr)<30)
   { lastStatus="Waiting bars/history"; UpdateDashboard(0,0,0,0,0,0,0,0,0,0,0); return; }

   double eF[],eM[],eS[],adxA[],adxP[],adxMi[],atrB[],rsiB[],macdM[],macdS[];
   if(!GetBuf(hEmaF,0,4,eF) || !GetBuf(hEmaM,0,4,eM) || !GetBuf(hEmaS,0,4,eS) ||
      !GetBuf(hAdx,0,3,adxA) || !GetBuf(hAdx,1,3,adxP) || !GetBuf(hAdx,2,3,adxMi) ||
      !GetBuf(hAtr,0,3,atrB) || !GetBuf(hRsi,0,3,rsiB) ||
      !GetBuf(hMacd,0,3,macdM) || !GetBuf(hMacd,1,3,macdS))
   { lastStatus="Waiting indicator data"; return; }
   // v2.34 H1 trend filter: M1 trend must agree with H1 (M1 alone is too noisy)
   double eF_H1[],eM_H1[],adxH1[],adxP_H1[],adxMi_H1[];
   bool h1OK=GetBuf(hEmaF_H1,0,3,eF_H1) && GetBuf(hEmaM_H1,0,3,eM_H1) &&
             GetBuf(hAdx_H1,0,3,adxH1) && GetBuf(hAdx_H1,1,3,adxP_H1) && GetBuf(hAdx_H1,2,3,adxMi_H1);
   double h1Close=iClose(_Symbol,PERIOD_H1,1);
   bool h1Bull=false,h1Bear=false;
   g_h1DataOK=h1OK;
   if(h1OK)
   {
      h1Bull=(eF_H1[1]>eM_H1[1] && h1Close>eF_H1[1] && adxH1[1]>=InpMinH1Adx && adxP_H1[1]>adxMi_H1[1]);
      h1Bear=(eF_H1[1]<eM_H1[1] && h1Close<eF_H1[1] && adxH1[1]>=InpMinH1Adx && adxMi_H1[1]>adxP_H1[1]);
   }
   else
   {
      // v2.35 fail-open: if H1 data is unavailable (e.g. Tester has no H1 history
      // loaded yet), do NOT block all entries - treat H1 as neutral. Without
      // this, Mode 2 (require agreement) blocked 100% of trades in Nov test.
      static bool warned=false;
      if(!warned){ Print("WARNING: H1 data unavailable - H1 filter bypassed (fail-open)"); warned=true; }
   }

   double atr=atrB[1]; if(atr<=0){ lastStatus="ATR zero"; return; }
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double liveClose=(bid+ask)/2.0;
   double liveOpen=iOpen(_Symbol,PERIOD_M1,0);
   // Volume ratio: live bar vs avg of last 10 closed bars (Super Fast momentum)
   long volLive=iTickVolume(_Symbol,PERIOD_M1,0);
   double volAvg=0; for(int k=1;k<=10;k++) volAvg+=(double)iTickVolume(_Symbol,PERIOD_M1,k); volAvg/=10.0;
   double volRatioLive=(volAvg>0)? (double)volLive/volAvg : 1.0;
   double volAvgClosed=0; for(int k=2;k<=11;k++) volAvgClosed+=(double)iTickVolume(_Symbol,PERIOD_M1,k); volAvgClosed/=10.0;
   double volRatioClosed=(volAvgClosed>0)? (double)iTickVolume(_Symbol,PERIOD_M1,1)/volAvgClosed : 1.0;
   double volRatio=MathMax(volRatioLive,volRatioClosed);
   // M1 ONLY score - use live EMA[0] for fast, closed EMA[1] for slow confirmation
   double macdHist=macdM[1]-macdS[1];
   int bull=0,bear=0;
   CalcTrendScore(bull,bear,eF[0],eM[0],eS[0],adxA[1],adxP[1],adxMi[1],rsiB[1],macdHist,macdM[1],volRatio,liveClose,liveOpen);
   // v2.33: measure REAL trend strength before any entry / management
   g_bullStrength=TrendStrength(true, adxA[1],adxA[2],adxP[1],adxMi[1],eF[0],eM[0],eS[0],liveClose,macdHist,rsiB[1],volRatio);
   g_bearStrength=TrendStrength(false,adxA[1],adxA[2],adxP[1],adxMi[1],eF[0],eM[0],eS[0],liveClose,macdHist,rsiB[1],volRatio);
   // v3.00: 15-candle Trend Pillar decides direction - M1 trend must be visible
   // in the last 15 candles, not just in one indicator snapshot.
   g_bullPillar=PillarScore(true);
   g_bearPillar=PillarScore(false);

   // Manage every tick - peak trail, partials, early cut, reversal close
   ManageOpenPositions(atr,bull,bear,eM[0],liveClose);

   double dummyE=0,dummyP=0,dummyV=0;
   int totalOpen=CountPos(POSITION_TYPE_BUY,false,dummyE,dummyP,dummyV);
   double dayPL=0; int wins=0,losses=0; GetTodayStats(dayPL,wins,losses);

   MqlDateTime now; TimeToStruct(TimeCurrent(),now);
   bool isWeekend=(now.day_of_week==0 || now.day_of_week==6);
   if(InpFridayFlatten && now.day_of_week==5 && now.hour>=22)
   {
      if(totalOpen>0) CloseAllManaged("Friday flatten");
      lastStatus="Friday flatten - no new trades";
      UpdateDashboard(bull,bear,adxA[1],adxP[1],adxMi[1],atr,totalOpen,dummyP,dayPL,wins,losses);
      return;
   }
   if(isWeekend && InpTradeMonToFri)
   {
      lastStatus="Weekend - market closed, managing only";
      UpdateDashboard(bull,bear,adxA[1],adxP[1],adxMi[1],atr,totalOpen,dummyP,dayPL,wins,losses);
      return;
   }
   if(InpEquityGuardPct>0 && dayStartBalance>0)
   {
      double dd=(dayStartBalance-AccountInfoDouble(ACCOUNT_EQUITY))/dayStartBalance*100.0;
      if(dd>=InpEquityGuardPct)
      {
         lastStatus=StringFormat("Equity guard %.1f%% hit - no new trades",dd);
         UpdateDashboard(bull,bear,adxA[1],adxP[1],adxMi[1],atr,totalOpen,dummyP,dayPL,wins,losses);
         return;
      }
   }
   // v3.00 HARD RULE: loss never bigger than profit - stop for the day if
   // realised day P/L reaches -InpMaxDailyLossUSD. No revenge trading.
   if(InpMaxDailyLossUSD>0 && dayPL<=-InpMaxDailyLossUSD)
   {
      lastStatus=StringFormat("Daily loss -$%.2f hit - no new trades today",InpMaxDailyLossUSD);
      UpdateDashboard(bull,bear,adxA[1],adxP[1],adxMi[1],atr,totalOpen,dummyP,dayPL,wins,losses);
      return;
   }
   if(atr<InpMinAtr || atr>InpMaxAtr)
   {
      lastStatus=StringFormat("ATR %.2f out of range [%.2f-%.2f] - no entry",atr,InpMinAtr,InpMaxAtr);
      UpdateDashboard(bull,bear,adxA[1],adxP[1],adxMi[1],atr,totalOpen,dummyP,dayPL,wins,losses);
      return;
   }
   long spreadPts=SymbolInfoInteger(_Symbol,SYMBOL_SPREAD);
   if(spreadPts>InpMaxSpreadPoints)
   {
      lastStatus=StringFormat("Spread %d > %d - no entry",spreadPts,InpMaxSpreadPoints);
      UpdateDashboard(bull,bear,adxA[1],adxP[1],adxMi[1],atr,totalOpen,dummyP,dayPL,wins,losses);
      return;
   }
   //--- Report fix: loss cooldown - no new entry for 5 min after a loss (stops flip-flop revenge)
   if(InpLossCooldownMin>0)
   {
      datetime ll=GetLastLossTime();
      if(ll>0 && (TimeCurrent()-ll) < InpLossCooldownMin*60)
      {
         lastStatus=StringFormat("Loss cooldown %d min - no entry",InpLossCooldownMin);
         UpdateDashboard(bull,bear,adxA[1],adxP[1],adxMi[1],atr,totalOpen,dummyP,dayPL,wins,losses);
         return;
      }
   }
   //--- v2.33 STRICT: max trades per day - stops overtrading (846/month in Nov)
   if(InpMaxTradesPerDay>0 && CountTodayTrades()>=InpMaxTradesPerDay)
   {
      lastStatus=StringFormat("Max %d trades/day reached - no entry",InpMaxTradesPerDay);
      UpdateDashboard(bull,bear,adxA[1],adxP[1],adxMi[1],atr,totalOpen,dummyP,dayPL,wins,losses);
      return;
   }
   //--- v2.34 closed-bar entry: enter ONLY on the first tick of a new M1 bar,
   // so the signal bar is already closed and confirmed - no tick-chase false breakouts.
   // Cooldown still applies. Manage/peak trail above still runs every tick.
   bool allowEntry=true;
   if(InpUseClosedBarEntry)
   {
      datetime curBar=iTime(_Symbol,PERIOD_M1,0);
      if(curBar==lastBarTime) allowEntry=false;
      else lastBarTime=curBar;
      if(TimeCurrent()-lastFastTradeTime < InpFastCooldownSec) allowEntry=false;
   }
   else if(InpSuperFastEntry)
   {
      if(TimeCurrent()-lastFastTradeTime < InpFastCooldownSec) allowEntry=false;
   }
   else
   {
      datetime barTime=iTime(_Symbol,PERIOD_M1,0);
      if(barTime==lastBarTime) allowEntry=false;
      else lastBarTime=barTime;
   }
   if(!allowEntry)
   {
      UpdateDashboard(bull,bear,adxA[1],adxP[1],adxMi[1],atr,totalOpen,dummyP,dayPL,wins,losses);
      return;
   }

   double close1=iClose(_Symbol,PERIOD_M1,1);
   double open1=iOpen(_Symbol,PERIOD_M1,1);
   double high1=iHigh(_Symbol,PERIOD_M1,1);
   double low1=iLow(_Symbol,PERIOD_M1,1);
   double swHigh=SwingHigh(InpSwingLookback,1);
   double swLow=SwingLow(InpSwingLookback,1);
   bool isTrend=(adxA[1]>=InpMinAdxTrend);
   bool isChop=!isTrend;
   bool volOK=(volRatio>=InpMinVolRatio);

   // Live Super Fast triggers (use ask/bid, not closed bar only)
   bool bullBreakLive=(InpUseBreakout && ask>swHigh && ask>eF[0]);
   bool bearBreakLive=(InpUseBreakout && bid<swLow && bid<eF[0]);
   bool bullPullLive=(InpUsePullback && low1<=eM[1] && ask>eF[0] && liveClose>liveOpen);
   bool bearPullLive=(InpUsePullback && high1>=eM[1] && bid<eF[0] && liveClose<liveOpen);
   bool bullBreakSlow=(InpUseBreakout && close1>swHigh && close1>open1);
   bool bearBreakSlow=(InpUseBreakout && close1<swLow && close1<open1);
   bool useLiveEntry=InpSuperFastEntry && !InpUseClosedBarEntry;
   bool bullBreak=useLiveEntry? bullBreakLive : bullBreakSlow;
   bool bearBreak=useLiveEntry? bearBreakLive : bearBreakSlow;
   bool bullPull=useLiveEntry? bullPullLive : (InpUsePullback && low1<=eM[1] && close1>eF[1] && close1>open1);
   bool bearPull=useLiveEntry? bearPullLive : (InpUsePullback && high1>=eM[1] && close1<eF[1] && close1<open1);
   bool bullMomentum=(liveClose>eF[0] && (!InpUseMacdFilter || macdHist>0) && (!InpUseRsiFilter || (rsiB[1]>50 && rsiB[1]<78)));
   // v4.00 strong entry candle: last closed candle body >=0.6 ATR and close near
   // the high (buy) / low (sell) - enter only on a candle with real influence.
   double body1=MathAbs(close1-open1);
   double range1=high1-low1; if(range1<=0) range1=atr;
   bool bullStrongCandle=(!InpUseMomentumCandle) || (body1>=atr*InpMinBodyAtr && close1>=high1-range1*0.25 && close1>open1);
   bool bearStrongCandle=(!InpUseMomentumCandle) || (body1>=atr*InpMinBodyAtr && close1<=low1+range1*0.25 && close1<open1);
   bool bearMomentum=(liveClose<eF[0] && (!InpUseMacdFilter || macdHist<0) && (!InpUseRsiFilter || (rsiB[1]<50 && rsiB[1]>22)));
   // Chop reversal triggers: RSI extreme + bounce off range edge (mean reversion, fast)
   bool bullChopBounce=(isChop && rsiB[1]<35 && liveClose>low1 && liveClose>eM[0]);
   bool bearChopBounce=(isChop && rsiB[1]>65 && liveClose<high1 && liveClose<eM[0]);

   // Dynamic score: strong trend (ADX>=25) needs only 60, not 65/70 - more scalps, same filter logic
   int effMinScore=InpMinTrendScore;
   int effGap=InpScoreGap;
   if(InpAggressiveMode && InpDynamicScore && adxA[1]>=InpDynamicScoreADX){ effMinScore=InpDynamicMinScore; effGap=8; }
   // Momentum-burst entry: EMA9>EMA21 + MACD rising + RSI 55-70 + 2 up closes - no breakout needed
   double macdHistPrev=macdM[2]-macdS[2];
   bool bullBurst=(InpUseMomentumEntry && g_bullStrength>=85 && liveClose>eF[0] && eF[0]>eM[0] && macdHist>0 && macdHist>=macdHistPrev && rsiB[1]>55 && rsiB[1]<72 && close1>open1);
   bool bearBurst=(InpUseMomentumEntry && g_bearStrength>=85 && liveClose<eF[0] && eF[0]<eM[0] && macdHist<0 && macdHist<=macdHistPrev && rsiB[1]<45 && rsiB[1]>28 && close1<open1);
   // v2.33 STRICT: enter ONLY on real strong trend - strength>=70, EMA fully aligned,
   // ADX rising, price beyond EMA9. No entry on weak / weakening / chop trend.
   bool bullEmaAlign=(!InpRequireEmaAlign) || (eF[0]>eM[0] && eM[0]>eS[0] && liveClose>eF[0]);
   bool bearEmaAlign=(!InpRequireEmaAlign) || (eF[0]<eM[0] && eM[0]<eS[0] && liveClose<eF[0]);
   bool adxRising=(!InpRequireAdxRising) || (adxA[1]>=adxA[2]);
   // v2.34 H1 filter: mode 2 = M1 buy needs H1 bull, M1 sell needs H1 bear;
   // mode 1 = only block the opposite H1 trend; mode 0 = off.
   bool bullH1OK=!g_h1DataOK || (InpH1FilterMode==0) || (InpH1FilterMode==1 && !h1Bear) || (InpH1FilterMode==2 && h1Bull);
   bool bearH1OK=!g_h1DataOK || (InpH1FilterMode==0) || (InpH1FilterMode==1 && !h1Bull) || (InpH1FilterMode==2 && h1Bear);
   // v3.00: Pillar gate - 15-candle trend must agree, score >=70, and pillar
   // must beat the opposite pillar by at least 20 (clear direction, no chop).
   bool bullTrendSig=(isTrend && bull>=effMinScore && bull-bear>=effGap && g_bullStrength>=InpMinTrendStrength && g_bullPillar>=InpMinPillarScore && g_bullPillar-g_bearPillar>=20 && bullEmaAlign && adxRising && bullH1OK && bullStrongCandle && adxP[1]>adxMi[1] && volOK && bullMomentum && (bullBreak||bullPull||bullBurst));
   bool bearTrendSig=(isTrend && bear>=effMinScore && bear-bull>=effGap && g_bearStrength>=InpMinTrendStrength && g_bearPillar>=InpMinPillarScore && g_bearPillar-g_bullPillar>=20 && bearEmaAlign && adxRising && bearH1OK && bearStrongCandle && adxMi[1]>adxP[1] && volOK && bearMomentum && (bearBreak||bearPull||bearBurst));
   bool bullChopSig=(InpUseChopMode && isChop && bull>=InpChopMinScore && bull-bear>=InpChopScoreGap && bullMomentum && (bullBreak||bullPull||bullChopBounce));
   bool bearChopSig=(InpUseChopMode && isChop && bear>=InpChopMinScore && bear-bull>=InpChopScoreGap && bearMomentum && (bearBreak||bearPull||bearChopBounce));
   bool bullSignal=bullTrendSig || bullChopSig;
   bool bearSignal=bearTrendSig || bearChopSig;
   bool chopMode=bullChopSig || bearChopSig;

   // Fast Reversal: opposite score already strong - flip now, do not wait for next bar.
   // ManageOpenPositions already closed the losing side this tick; CloseOpposite below
   // clears any remainder so the flip opens in the same tick.
   if(InpUseFastReversal && bullSignal && bear>=InpEarlyCutScore) { /* flip allowed */ }
   if(InpUseFastReversal && bearSignal && bull>=InpEarlyCutScore) { /* flip allowed */ }

   long stopsPts=SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL);
   double minStopDist=(stopsPts+15)*_Point;
   lastStatus=StringFormat("M1 Score B%d/S%d ADX %.1f %s Vol x%.1f TS B%d/S%d Pillar B%d/S%d H1 %s",bull,bear,adxA[1],isTrend?"TREND":"CHOP",volRatio,g_bullStrength,g_bearStrength,g_bullPillar,g_bearPillar,(!g_h1DataOK)?"NO-DATA":(h1Bull?"BULL":(h1Bear?"BEAR":"FLAT")));

   if(bullSignal)
   {
      CloseOpposite(POSITION_TYPE_SELL);
      double lastE=0,buyP=0,buyV=0;
      int buyCount=CountPos(POSITION_TYPE_BUY,true,lastE,buyP,buyV);
      if(buyCount>=InpMaxOpenPositions){ lastStatus="Max positions reached"; }
      else if(buyV>=InpMaxTotalVolume){ lastStatus="Max total volume reached"; }
      else if(TotalRiskPct(atr)>=InpMaxTotalRiskPct){ lastStatus="Max total risk reached"; }
      else
      {
         bool spacingOK=(buyCount==0) || ((ask-lastE)>=atr*InpPyramidStepATR);
         bool profitOK=!InpPyramidNeedProfit || buyCount==0 || buyP>0;
         bool scoreOK=(buyCount==0) || (bull>=InpPyramidMinScore) || (InpAggressiveMode && bull>=InpDynamicMinScore);
         if(spacingOK && profitOK && scoreOK)
         {
            double slMult=chopMode? InpChopSlAtrMult : InpSlAtrMult;
            double structSL=MathMin(ask-(atr*slMult), swLow-atr*0.3);
            double slDist=ask-structSL;
            double slMin=chopMode? atr*0.5 : atr*InpSlMinAtrMult;
            double slMax=chopMode? atr*InpChopSlAtrMult : atr*InpSlMaxAtrMult;
            slDist=MathMax(slMin,MathMin(slMax,slDist));
            slDist=MathMax(slDist,minStopDist);
            double lot=CalcLot(slDist,buyCount);
            double tpDist=chopMode? MathMax(atr*InpChopTpAtrMult, MinProfitDist(lot)) : atr*InpTpAtrMult;
            if(chopMode) tpDist=MathMax(tpDist, slDist*1.2); // Report fix: chop TP must exceed SL, never TP<SL
            tpDist=MathMax(tpDist, slDist*3.0); // v4.00: TP >= 3x SL - structural SL is wide, TP must be 3x wider
            double sl=NormalizeDouble(ask-slDist,_Digits);
            double tp=NormalizeDouble(ask+tpDist,_Digits);
            if(trade.Buy(lot,_Symbol,ask,sl,tp,InpTradeComment))
            { RegisterNewest(lot,slDist); lastFastTradeTime=TimeCurrent(); lastStatus=chopMode? "BUY Chop +$0.50 scalp" : ((buyCount==0)?"BUY Trend Executed":"BUY Pyramid + layer"); Print(lastStatus," Lot ",lot," @ ",ask," SL ",sl," TP ",tp," Score ",bull," Mode ",chopMode?"CHOP":"TREND"); }
            else { lastStatus="BUY Failed: "+IntegerToString(trade.ResultRetcode()); Print(lastStatus); }
         }
         else lastStatus="BUY pyramid spacing/profit/score not met";
      }
   }
   else if(bearSignal)
   {
      CloseOpposite(POSITION_TYPE_BUY);
      double lastE=0,sellP=0,sellV=0;
      int sellCount=CountPos(POSITION_TYPE_SELL,true,lastE,sellP,sellV);
      if(sellCount>=InpMaxOpenPositions){ lastStatus="Max positions reached"; }
      else if(sellV>=InpMaxTotalVolume){ lastStatus="Max total volume reached"; }
      else if(TotalRiskPct(atr)>=InpMaxTotalRiskPct){ lastStatus="Max total risk reached"; }
      else
      {
         bool spacingOK=(sellCount==0) || ((lastE-bid)>=atr*InpPyramidStepATR);
         bool profitOK=!InpPyramidNeedProfit || sellCount==0 || sellP>0;
         bool scoreOK=(sellCount==0) || (bear>=InpPyramidMinScore) || (InpAggressiveMode && bear>=InpDynamicMinScore);
         if(spacingOK && profitOK && scoreOK)
         {
            double slMult=chopMode? InpChopSlAtrMult : InpSlAtrMult;
            double structSL=MathMax(bid+(atr*slMult), swHigh+atr*0.3);
            double slDist=structSL-bid;
            double slMin=chopMode? atr*0.5 : atr*InpSlMinAtrMult;
            double slMax=chopMode? atr*InpChopSlAtrMult : atr*InpSlMaxAtrMult;
            slDist=MathMax(slMin,MathMin(slMax,slDist));
            slDist=MathMax(slDist,minStopDist);
            double lot=CalcLot(slDist,sellCount);
            double tpDist=chopMode? MathMax(atr*InpChopTpAtrMult, MinProfitDist(lot)) : atr*InpTpAtrMult;
            if(chopMode) tpDist=MathMax(tpDist, slDist*1.2); // Report fix: chop TP must exceed SL, never TP<SL
            tpDist=MathMax(tpDist, slDist*3.0); // v4.00: TP >= 3x SL - structural SL is wide, TP must be 3x wider
            double sl=NormalizeDouble(bid+slDist,_Digits);
            double tp=NormalizeDouble(bid-tpDist,_Digits);
            if(trade.Sell(lot,_Symbol,bid,sl,tp,InpTradeComment))
            { RegisterNewest(lot,slDist); lastFastTradeTime=TimeCurrent(); lastStatus=chopMode? "SELL Chop +$0.50 scalp" : ((sellCount==0)?"SELL Trend Executed":"SELL Pyramid + layer"); Print(lastStatus," Lot ",lot," @ ",bid," SL ",sl," TP ",tp," Score ",bear," Mode ",chopMode?"CHOP":"TREND"); }
            else { lastStatus="SELL Failed: "+IntegerToString(trade.ResultRetcode()); Print(lastStatus); }
         }
         else lastStatus="SELL pyramid spacing/profit/score not met";
      }
   }
   UpdateDashboard(bull,bear,adxA[1],adxP[1],adxMi[1],atr,totalOpen,dummyP,dayPL,wins,losses);
}
//+------------------------------------------------------------------+
//| v2.20 notes:                                                     |
//| - M1 ONLY Score: EMA35+ADX25+RSI15+MACD15+Vol10=100, ADX>=20 trend |
//| - Chop: ADX<20, Score>=55, TP=max(0.7 ATR, $0.50+spread dist).    |
//| - Super Fast: tick entry, peak trail 0.35 ATR, flip on reversal.  |
//| - Profit>>Loss: SL 1.6 ATR, early cut, 50% @ +1R, 30% @ +2R.      |
//| - No martingale/grid/hedge/lock, no daily trade limit (guard=0). |
//| - Pyramid ONLY in profit + score>=70 + spacing 0.8 ATR, lot      |
//|   decays 0.80^n, total risk capped at 2%.                         |
//| - TEST on DEMO / Strategy Tester M1 first, then LIVE small lot.   |
//+------------------------------------------------------------------+
