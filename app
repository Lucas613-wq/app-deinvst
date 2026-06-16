import React, { useState, useMemo } from "react";
import { 
  TrendingUp, 
  DollarSign, 
  Calendar, 
  Percent, 
  ArrowRight, 
  MinusCircle, 
  Plus, 
  FileText, 
  Download, 
  ChevronRight, 
  History,
  Info
} from "lucide-react";
import { VFInputs, RedemptionRecord } from "../types";
import AIAdvisor from "./AIAdvisor";

export default function VFCalculator() {
  const [inputs, setInputs] = useState<VFInputs>({
    pv: 10000,
    rate: 1.0,
    pmt: 500,
    periods: 24,
  });

  // State to simulate redemptions on top of the calculated VF
  const [redemptions, setRedemptions] = useState<RedemptionRecord[]>([]);
  const [withdrawAmountInput, setWithdrawAmountInput] = useState<string>("");
  const [withdrawError, setWithdrawError] = useState<string | null>(null);

  // Handler for state edits
  const handleInputChange = (field: keyof VFInputs, val: string) => {
    const parsed = parseFloat(val);
    setInputs((prev) => ({
      ...prev,
      [field]: isNaN(parsed) ? 0 : parsed,
    }));
  };

  // Compile monthly timeline simulated row-by-row
  const monthlyTimeline = useMemo(() => {
    const list = [];
    let currentBalance = inputs.pv;
    let totalInvested = inputs.pv;
    let totalInterest = 0;

    // Month 0
    list.push({
      month: 0,
      balance: currentBalance,
      interestEarned: 0,
      monthlyDeposit: 0,
      cumulativeInvested: totalInvested,
      cumulativeInterest: totalInterest,
    });

    for (let m = 1; m <= inputs.periods; m++) {
      const startBalance = currentBalance;
      const interestEarned = startBalance * (inputs.rate / 100);
      const monthlyDeposit = inputs.pmt;
      currentBalance = startBalance + interestEarned + monthlyDeposit;

      totalInvested += monthlyDeposit;
      totalInterest += interestEarned;

      list.push({
        month: m,
        balance: currentBalance,
        interestEarned,
        monthlyDeposit,
        cumulativeInvested: totalInvested,
        cumulativeInterest: totalInterest,
      });
    }

    return list;
  }, [inputs]);

  // Read calculated future value from simulation endpoint
  const calculatedVf = useMemo(() => {
    if (monthlyTimeline.length === 0) return 0;
    return monthlyTimeline[monthlyTimeline.length - 1].balance;
  }, [monthlyTimeline]);

  // Calculated current available balance after subtracting previous redemptions
  const totalWithdrawnAmount = useMemo(() => {
    return redemptions.reduce((acc, r) => acc + r.amountRequested, 0);
  }, [redemptions]);

  const currentAvailableBalance = useMemo(() => {
    return Math.max(0, calculatedVf - totalWithdrawnAmount);
  }, [calculatedVf, totalWithdrawnAmount]);

  // Determine IR Tax Rate based on months held
  const getTaxRate = (months: number): number => {
    if (months <= 6) return 22.5;  // 180 days
    if (months <= 12) return 20.0; // 360 days
    if (months <= 24) return 17.5; // 720 days
    return 15.0;                   // Above 2 years
  };

  // Perform safe redemption
  const handleRedeem = (e: React.FormEvent) => {
    e.preventDefault();
    setWithdrawError(null);
    const amount = parseFloat(withdrawAmountInput);
    if (isNaN(amount) || amount <= 0) {
      setWithdrawError("Por favor, informe um valor de resgate válido maior que zero.");
      return;
    }

    if (amount > currentAvailableBalance) {
      setWithdrawError(`Valor indisponível para resgate. Limite máximo atual: R$ ${currentAvailableBalance.toLocaleString("pt-BR", { scale: 2, minimumFractionDigits: 2 })}`);
      return;
    }

    const taxPercent = getTaxRate(inputs.periods);
    const taxValue = amount * (taxPercent / 100);
    const netCash = amount - taxValue;

    const newRecord: RedemptionRecord = {
      id: Math.random().toString(36).substr(2, 9),
      timestamp: new Date().toLocaleTimeString("pt-BR", { hour: "2-digit", minute: "2-digit" }),
      monthsHeld: inputs.periods,
      amountRequested: amount,
      availableBefore: currentAvailableBalance,
      remainingAfter: currentAvailableBalance - amount,
      taxRatePercent: taxPercent,
      taxPaidValue: taxValue,
      netWithdrawn: netCash,
    };

    setRedemptions([newRecord, ...redemptions]);
    setWithdrawAmountInput("");
  };

  // Clear redemption simulation logs
  const clearRedemptions = () => {
    setRedemptions([]);
  };

  // SVG Chart Dimensions & Computations
  const chartProps = useMemo(() => {
    const width = 500;
    const height = 180;
    const padding = 20;

    const maxVal = Math.max(...monthlyTimeline.map((d) => d.balance), 1000);
    const minVal = 0;

    const points = monthlyTimeline.map((d) => {
      // Avoid division by zero
      const x = padding + (d.month / inputs.periods) * (width - padding * 2);
      const y = height - padding - ((d.balance - minVal) / (maxVal - minVal)) * (height - padding * 2);
      return { x, y, ...d };
    });

    const pathData = points
      .map((p, i) => `${i === 0 ? "M" : "L"} ${p.x} ${p.y}`)
      .join(" ");

    // Fill path under linear line chart for nice background look
    const areaPathData = points.length > 0 
      ? `${pathData} L ${points[points.length - 1].x} ${height - padding} L ${points[0].x} ${height - padding} Z` 
      : "";

    return { width, height, points, pathData, areaPathData, maxVal };
  }, [monthlyTimeline, inputs.periods]);

  return (
    <div className="grid grid-cols-1 lg:grid-cols-12 gap-8">
      {/* Parameters Panel */}
      <div className="lg:col-span-5 bg-white border border-slate-200 rounded-2xl p-6 shadow-sm flex flex-col justify-between">
        <div>
          <div className="flex items-center gap-2 pb-4 mb-6 border-b border-slate-100">
            <div className="h-8 w-8 rounded-lg bg-emerald-100 flex items-center justify-center text-emerald-700">
              <TrendingUp className="h-5 w-5" />
            </div>
            <div>
              <h3 className="font-sans font-bold text-slate-900 text-sm">
                Futuro Investido (VF)
              </h3>
              <p className="font-sans text-[11px] text-slate-500">
                Simule crescimento por juros compostos
              </p>
            </div>
          </div>

          <form className="space-y-4">
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1.5 flex items-center gap-1.5">
                <DollarSign className="h-3.5 w-3.5 text-slate-400" />
                Aporte Inicial (PV)
              </label>
              <div className="relative">
                <span className="absolute left-3 top-2.5 text-slate-400 font-sans text-xs">R$</span>
                <input
                  id="inputs-pv"
                  type="number"
                  value={inputs.pv || ""}
                  onChange={(e) => handleInputChange("pv", e.target.value)}
                  placeholder="0,00"
                  className="w-full bg-slate-50 hover:bg-slate-100/70 border border-slate-200 rounded-xl py-2 pl-9 pr-4 font-sans text-sm font-semibold focus:bg-white focus:outline-none focus:ring-2 focus:ring-emerald-500/20 focus:border-emerald-600 transition-all text-slate-800"
                />
              </div>
            </div>

            <div className="grid grid-cols-2 gap-4">
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1.5 flex items-center gap-1.5">
                  <Percent className="h-3.5 w-3.5 text-slate-400" />
                  Taxa Mensal (i)
                </label>
                <div className="relative">
                  <span className="absolute right-3 top-2.5 text-slate-400 font-sans text-xs">% a.m.</span>
                  <input
                    id="inputs-rate"
                    type="number"
                    step="0.01"
                    value={inputs.rate || ""}
                    onChange={(e) => handleInputChange("rate", e.target.value)}
                    placeholder="0,00"
                    className="w-full bg-slate-50 hover:bg-slate-100/70 border border-slate-200 rounded-xl py-2 pl-4 pr-14 font-sans text-sm font-semibold focus:bg-white focus:outline-none focus:ring-2 focus:ring-emerald-500/20 focus:border-emerald-600 transition-all text-slate-800"
                  />
                </div>
              </div>

              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1.5 flex items-center gap-1.5">
                  <Calendar className="h-3.5 w-3.5 text-slate-400" />
                  Período (n)
                </label>
                <div className="relative">
                  <span className="absolute right-3 top-2.5 text-slate-400 font-sans text-xs">meses</span>
                  <input
                    id="inputs-periods"
                    type="number"
                    value={inputs.periods || ""}
                    onChange={(e) => handleInputChange("periods", e.target.value)}
                    placeholder="ex: 12"
                    className="w-full bg-slate-50 hover:bg-slate-100/70 border border-slate-200 rounded-xl py-2 pl-4 pr-14 font-sans text-sm font-semibold focus:bg-white focus:outline-none focus:ring-2 focus:ring-emerald-500/20 focus:border-emerald-600 transition-all text-slate-800"
                  />
                </div>
              </div>
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1.5 flex items-center gap-1.5">
                <Plus className="h-3.5 w-3.5 text-slate-400" />
                Aaportes Mensais (PMT)
              </label>
              <div className="relative">
                <span className="absolute left-3 top-2.5 text-slate-400 font-sans text-xs">R$</span>
                <input
                  id="inputs-pmt"
                  type="number"
                  value={inputs.pmt || ""}
                  onChange={(e) => handleInputChange("pmt", e.target.value)}
                  placeholder="Aportes extras a cada mês"
                  className="w-full bg-slate-50 hover:bg-slate-100/70 border border-slate-200 rounded-xl py-2 pl-9 pr-4 font-sans text-sm font-semibold focus:bg-white focus:outline-none focus:ring-2 focus:ring-emerald-500/20 focus:border-emerald-600 transition-all text-slate-800"
                />
              </div>
            </div>
          </form>
        </div>

        {/* Dynamic Redemption Action Box */}
        <div className="mt-8 pt-6 border-t border-slate-100 bg-slate-50/70 p-4 rounded-xl border border-slate-200/50">
          <h4 className="font-sans font-bold text-slate-800 text-xs mb-1.5 flex items-center gap-1.5">
            <MinusCircle className="h-4 w-4 text-emerald-600" />
            Efetuar Resgate do Investimento
          </h4>
          <p className="font-sans text-[11px] text-slate-500 mb-3">
            O resgate deduzirá o saldo do investimento acumulado de R$ {calculatedVf.toLocaleString("pt-BR", { maximumFractionDigits: 2 })}.
          </p>
          
          {withdrawError && (
            <div className="text-[11px] font-sans text-rose-600 font-semibold mb-3 bg-rose-50 border border-rose-100 p-2 rounded-lg flex items-start gap-1">
              <span className="shrink-0">⚠️</span>
              <span>{withdrawError}</span>
            </div>
          )}

          <form onSubmit={handleRedeem} className="flex gap-2">
            <div className="relative flex-1">
              <span className="absolute left-2.5 top-2 text-slate-400 font-sans text-xs">R$</span>
              <input
                id="withdraw-amount"
                type="number"
                value={withdrawAmountInput}
                onChange={(e) => setWithdrawAmountInput(e.target.value)}
                placeholder="Valor do saque"
                className="w-full bg-white border border-slate-200 rounded-lg py-1.5 pl-7 pr-3 font-sans text-xs font-semibold focus:outline-none focus:border-emerald-600 text-slate-800"
              />
            </div>
            <button
              id="btn-redeem"
              type="submit"
              className="bg-emerald-600 hover:bg-emerald-700 text-white font-sans text-xs font-semibold px-4 py-1.5 rounded-lg transition-colors cursor-pointer"
            >
              Resgatar
            </button>
          </form>
        </div>
      </div>

      {/* Visual Workspace and Results Chart */}
      <div className="lg:col-span-7 flex flex-col gap-6">
        {/* Metric Cards Grid */}
        <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
          <div className="bg-slate-900 text-white p-5 rounded-2xl relative overflow-hidden shadow-sm">
            <div className="absolute right-[-10px] top-[-10px] h-20 w-20 rounded-full bg-emerald-500/10" />
            <span className="text-[10px] font-sans text-emerald-400 font-bold uppercase tracking-wider">
              Valor Futuro (VF)
            </span>
            <h2 className="text-xl font-sans font-extrabold mt-1 tracking-tight">
              R$ {calculatedVf.toLocaleString("pt-BR", { minimumFractionDigits: 2, maximumFractionDigits: 2 })}
            </h2>
            <p className="text-[10px] font-sans text-slate-400 mt-1 leading-normal">
              Bruto estimado acumulado
            </p>
          </div>

          <div className="bg-white border border-slate-200 p-5 rounded-2xl relative overflow-hidden shadow-sm">
            <span className="text-[10px] font-sans text-indigo-500 font-bold uppercase tracking-wider">
              Saldo Líquido Atual
            </span>
            <h2 className="text-xl font-sans font-extrabold mt-1 text-slate-900 tracking-tight">
              R$ {currentAvailableBalance.toLocaleString("pt-BR", { minimumFractionDigits: 2, maximumFractionDigits: 2 })}
            </h2>
            <p className="text-[10px] font-sans text-slate-500 mt-1 leading-normal">
              Após {redemptions.length} resgate(s) sim.
            </p>
          </div>

          <div className="bg-white border border-slate-200 p-5 rounded-2xl relative overflow-hidden shadow-sm">
            <span className="text-[10px] font-sans text-amber-600 font-semibold uppercase tracking-wider">
              Juros Líquidos Ganhos
            </span>
            <h2 className="text-xl font-sans font-extrabold mt-1 text-slate-900 tracking-tight">
              R$ {monthlyTimeline[monthlyTimeline.length - 1]?.cumulativeInterest.toLocaleString("pt-BR", { minimumFractionDigits: 2, maximumFractionDigits: 2 })}
            </h2>
            <p className="text-[10px] font-sans text-slate-500 mt-1 leading-normal">
              Rendimento puro do tempo
            </p>
          </div>
        </div>

        {/* Gorgeous custom SVG Line Chart */}
        <div className="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm">
          <div className="flex items-center justify-between mb-4">
            <h4 className="font-sans font-bold text-slate-800 text-xs flex items-center gap-1.5">
              <TrendingUp className="h-4 w-4 text-emerald-600" />
              Curva de Acumulação Mensal
            </h4>
            <span className="text-[10px] text-slate-500 font-mono">
              PV: R$ {inputs.pv.toLocaleString()} | PMT: R$ {inputs.pmt}/mês
            </span>
          </div>

          <div className="relative w-full overflow-hidden">
            <svg
              viewBox={`0 0 ${chartProps.width} ${chartProps.height}`}
              className="w-full h-auto overflow-visible select-none"
            >
              {/* Grid Lines */}
              <line x1="20" y1="20" x2="480" y2="20" stroke="#f1f5f9" strokeWidth="1" />
              <line x1="20" y1="80" x2="480" y2="80" stroke="#f1f5f9" strokeWidth="1" />
              <line x1="20" y1="140" x2="480" y2="140" stroke="#f1f5f9" strokeWidth="1" />
              <line x1="20" y1="160" x2="480" y2="160" stroke="#e2e8f0" strokeWidth="1.5" />

              {/* Area Under Curve */}
              {chartProps.areaPathData && (
                <path
                  d={chartProps.areaPathData}
                  fill="url(#emerald-gradient)"
                  opacity="0.1"
                />
              )}

              {/* Curve Line */}
              {chartProps.pathData && (
                <path
                  d={chartProps.pathData}
                  fill="none"
                  stroke="#10b981"
                  strokeWidth="2.5"
                  strokeLinecap="round"
                />
              )}

              {/* Hot points - Start and Finish */}
              {chartProps.points.length > 0 && (
                <>
                  {/* First item */}
                  <circle
                    cx={chartProps.points[0].x}
                    cy={chartProps.points[0].y}
                    r="4"
                    fill="#10b981"
                    stroke="#ffffff"
                    strokeWidth="1.5"
                  />
                  {/* Last item */}
                  <circle
                    cx={chartProps.points[chartProps.points.length - 1].x}
                    cy={chartProps.points[chartProps.points.length - 1].y}
                    r="5"
                    fill="#059669"
                    stroke="#ffffff"
                    strokeWidth="2"
                  />
                </>
              )}

              {/* Gradients definitions */}
              <defs>
                <linearGradient id="emerald-gradient" x1="0" y1="0" x2="0" y2="1">
                  <stop offset="0%" stopColor="#10b981" />
                  <stop offset="100%" stopColor="#10b981" stopOpacity="0" />
                </linearGradient>
              </defs>
            </svg>
          </div>

          <div className="flex justify-between font-mono text-[9px] text-slate-400 mt-2.5">
            <span>Mês 0</span>
            <span>Mês {Math.round(inputs.periods / 2)}</span>
            <span>Mês {inputs.periods}</span>
          </div>
        </div>

        {/* Redemption list and Withdraw statement (Extrato do resgate no período) */}
        {redemptions.length > 0 && (
          <div className="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm">
            <div className="flex items-center justify-between pb-3.5 mb-3.5 border-b border-slate-100">
              <h4 className="font-sans font-bold text-slate-800 text-xs flex items-center gap-1.5">
                <History className="h-4 w-4 text-emerald-600" />
                Extrato de Resgates no Período (IOF e IR)
              </h4>
              <button
                id="btn-clear-redemptions"
                onClick={clearRedemptions}
                className="text-[10px] font-sans font-bold text-rose-600 hover:text-rose-700 hover:underline inline-flex items-center gap-1 cursor-pointer"
              >
                Limpar Extrato
              </button>
            </div>

            <div className="space-y-3 max-h-[180px] overflow-y-auto custom-scrollbar">
              {redemptions.map((r) => (
                <div key={r.id} className="p-3 bg-slate-50 hover:bg-slate-100 border border-slate-200/50 rounded-xl flex flex-col sm:flex-row sm:items-center justify-between gap-3 text-xs">
                  <div>
                    <div className="flex items-center gap-1.5">
                      <span className="font-semibold text-slate-800 font-sans">
                        Saque Efetuado
                      </span>
                      <span className="text-[10px] text-slate-500 font-mono">
                        {r.timestamp}
                      </span>
                    </div>
                    <div className="text-[11px] text-slate-500 font-sans mt-0.5">
                      Duração de permanência: {r.monthsHeld} meses • Alíquota IR: <strong className="text-slate-700 font-semibold">{r.taxRatePercent}%</strong>
                    </div>
                  </div>

                  <div className="sm:text-right font-mono self-start sm:self-center">
                    <div className="font-bold text-rose-600 text-sm">
                      - R$ {r.amountRequested.toLocaleString("pt-BR", { minimumFractionDigits: 2 })}
                    </div>
                    <div className="text-[10px] text-slate-500">
                      Rend. retidos IR: R$ {r.taxPaidValue.toLocaleString("pt-BR", { minimumFractionDigits: 2 })} | Cr.: <strong className="text-emerald-700 font-bold">R$ {r.netWithdrawn.toLocaleString("pt-BR", { minimumFractionDigits: 2 })}</strong>
                    </div>
                  </div>
                </div>
              ))}
            </div>

            <div className="mt-4 flex items-start gap-1.5 bg-indigo-50/50 border border-indigo-100/60 text-slate-700 p-3 rounded-xl text-xs font-sans">
              <Info className="h-4 w-4 text-indigo-500 shrink-0 mt-0.5" />
              <p className="leading-relaxed text-[11px]">
                No Brasil, investimentos mantidos acima de 720 dias ({">"}24 meses) possuem a menor alíquota brasileira fixa de IR regressivo que é de <strong>15%</strong>. Menor tempo paga até 22,5%.
              </p>
            </div>
          </div>
        )}

        {/* Gemini AI advisor report block */}
        <AIAdvisor 
          type="vf" 
          inputs={{
            pv: inputs.pv,
            rate: inputs.rate,
            pmt: inputs.pmt,
            periods: inputs.periods,
            vfResult: calculatedVf,
          }}
          buttonLabel="Obter Teste de Mesa IA e Análise de Investimento"
        />
      </div>
    </div>
  );
}
