# Gold M1 TrendRider — v4.00 AI-History Style

File: `Gold_M1_TrendRider_24x5_v4.mq5` (1092 lines, pure ASCII)
Base: v3.00 → ធ្វើតាមគោលការណ៍ EA AI ដែលអ្នកឃើញចំណេញ $50/ថ្ងៃ

## អ្វីដែលខ្ញុំឃើញក្នុង Screenshot របស់អ្នក (ត្រូវនិយាយត្រង់)
- Chart XAUUSD M1 Nov 27, តម្លៃ ~3620-3638, ព្រួញ SELL/BUY ជាច្រើន — EA នោះចូល trade **ញឹកញាប់ និង stack** ពេល Trend ត្រូវ។
- តែ labels ខ្លះបង្ហាញ **SELL 1 lot: -$136.20, -$164.00, -$70.10** — នោះជា **ខាត** មិនមែនចំណេញទេ ហើយ 1 lot លើ $250 គឺមិនអាចទៅរួចដោយ margin។ ដូច្នេះ screenshot នេះ **មិនមែនជាភស្តុតាងថា $50/ថ្ងៃ សុវត្ថិភាពទេ** — វាបង្ហាញថា EA នោះ stack lot ធំ និងទ្រាំ floating loss ធំ។
- **$50/ថ្ងៃ លើ $250 = 20%/ថ្ងៃ** — មិនអាចទ្រទ្រង់បានយូរទេ បើគ្មាន lot ធំ / risk ធំ។ **កន្លះលាន Positions/ខែ** ក៏មិនអាចទៅរួចដែរ (spread តែឯង ~$0.38 × 500,000 = $190,000)។
- អ្វីដែលខ្ញុំយកពី EA នោះមកធ្វើគឺ **គោលការណ៍** មិនមែន lot ធំទេ: ចូលត្រូវទិស, ទុកកម្លាំងកើបធំ, SL ផុតពី retracement, stack ពេល Trend ត្រូវ។

## គោលការណ៍ 4 យ៉ាងក្នុង v4
### 1. ចូលត្រូវទិស — ស្លាប់រស់នៅត្រង់នេះ
- Pillar 15 ទៀន >=70 + Trend Strength >=60 + Score 70 + H1 Mode 1 + Closed-Bar
- **ថ្មី: Strong Candle** — ទៀនចុង body >= **0.6 ATR** និង close នៅ **25% ខាងលើ/ក្រោម** នៃ range — ចូលតែពេលទៀនមានឥទ្ធិពលពិត

### 2. SL ផុតពីកម្លាំងថយ (Retracement Zone)
- ពីមុន SL 0.5-0.9 ATR — **នៅក្នុង noise** ត្រូវ hit រាល់លើក (V3: Nov 5 winner +$4.77 → -$1.33)
- ឥឡូវ **SL 1.5 ATR min, max 4.0 ATR + Swing structure + 0.3 ATR buffer** — SL នៅក្រោម Swing Low / លើ Swing High ដែល retracement ធម្មតាមិនដល់
- Lot នៅ 0.01 — SL $3-5 = ខាត $3-5/trade អតិបរមា មិនមែន $136 ដូច screenshot ទេ
- **លែងមាន Grace Cut -0.5R ទៀត** — retracement ដល់ -0.5R ជារឿងធម្មតា កាត់តែពេល opposite trend បញ្ជាក់ ឬ EMA flip

### 3. ទុកកម្លាំងកើបចំណេញធំ (Hold Big Trend)
- **TP >= 3× SL** (ពី 2×) — Runner TP **12 ATR**
- Partial1 40% @ +3R, Partial2 30% @ +6R
- **Stepped Trail បន្ថែម:** +1R lock +0.5R | +2R lock +1.0R | +3R lock +2.0R | +4R lock +3.0R | **+6R lock +4.0R | +8R lock +6.0R**
- Peak Trail **1.00 ATR** (ពី 0.80) — retracement ធម្មតាមិនកាត់ runner ទៀត, Peak Min **$1.50**

### 4. Stacking — បើក Positions បណ្តាក់គ្នាពេល Trend ត្រូវ
- Max Positions **10** (ពី 5), Max Total Volume **0.10**, Step **0.5 ATR**, Lot decay **0.90** (layer ក្រោយស្ទើរតែស្មើ layer មុន)
- បន្ថែម layer តែពេល Basket ចំណេញ + Pillar/Score/H1 ត្រូវ + Cooldown **30s**
- Max **20 trades/ថ្ងៃ**, Daily Loss Guard **-$10**

## របៀប Test
1. Remove v3, Copy v4 → Compile F7 (0 errors).
2. **Tester M1, Nov 1-30, Deposit $250** → ប្រៀបធៀបជាមួយ v3: Net -$3.92, PF 0.61, 11 trades, Win 27.3%, Avg Win $2.00 / Avg Loss -$1.24, Max Loss -$1.81.
3. v4 ឆ្លងលុះត្រា: **PF >1.0, Win >=50%, Avg Win >= Avg Loss, DD <30%, Max Loss <= $5** — ហើយ **គ្មាន trade ណា hit SL ក្នុង <30 វិនាទី** ទៀត (SL ផុតពី retracement ត្រូវការពារ)។
4. បន្ទាប់មក Tester **Dec 1-3 ($100)** → ទាំង 2 ខែឆ្លងទើប **Demo Live 24-48h** → ចាំ LIVE លុយតូច MaxOpenPositions=1 សិន។

## ការព្រមាន (សំខាន់)
- v4 មិនទាន់ compile/backtest នៅទីនេះទេ (គ្មាន MT5) — ត្រួតតែ braces/parens + ASCII។
- v4 **មិនសន្យា $50/ថ្ងៃទេ** — គ្មាន EA ណាសន្យា 20%/ថ្ងៃដោយសុវត្ថិភាពបានទេ។ បើ Nov test PF នៅ <1.0 ទៀត ត្រូវឈប់ — M1 scalping លើ XAUUSD មិនចំណេញដោយរចនាសម្ព័ន្ធនេះ។
- កុំដាក់ lot 1.00 ដូច screenshot — 0.01 lot លើ $250 គឺជាអតិបរមាដែលមានសុវត្ថិភាព។
