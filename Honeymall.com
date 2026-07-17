import React, { useState, useEffect } from 'react';
import {
export interface UserAccount {
  email: string;
  role: 'user' | 'admin';
  balance: number;
  referredBy?: string;
  inviteRewarded?: boolean;
}

export interface Withdrawal {
  id: string;
  email: string;
  amount: number;
  method: 'upi' | 'bank';
  details: string;
  status: 'pending' | 'approved' | 'rejected';
  timestamp: string;
}

export interface Bet {
  id: string;
  playerEmail: string;
  gameInterval: '1m' | '3m';
  periodId: string;
  type: 'color' | 'number';
  selection: string;
  amount: number;
  status: 'pending' | 'won' | 'lost';
  payout: number;
  timestamp: string;
}

export interface GameHistoryEntry {
  periodId: string;
  winningNumber: number;
  winningColors: ('green' | 'red' | 'violet')[];
  timestamp: string;
}

export interface AdminStats {
  totalUsersCount: number;
  totalBetsCount: number;
  totalBetsAmount: number;
  totalPayoutAmount: number;
  overrideWinningNumber1m: number | null;
  overrideWinningNumber3m: number | null;
  users: UserAccount[];
  withdrawals?: Withdrawal[];
  recharges?: RechargeRequest[];
  pendingBets1m?: Bet[];
  pendingBets3m?: Bet[];
  settledBetsList?: Bet[];
}

export interface RechargeRequest {
  id: string;
  email: string;
  amount: number;
  utr: string;
  screenshot?: string; // base64 representation
  status: 'pending' | 'approved' | 'rejected';
  timestamp: string;
}

export interface AIPrediction {
  periodId: string;
  predictedColor: 'green' | 'red' | 'violet';
  predictedNumber: number;
  confidence: number;
  analysis: string;
}  CreditCard,
  Lock,
  Smartphone,
  QrCode,
  Globe,
  Copy,
  Check,
  Loader2,
  ChevronRight,
  AlertCircle,
  ArrowLeft,
  CheckCircle2,
  Wallet
} from 'lucide-react';

interface PaymentGatewayProps {
  amount: number;
  onSuccess: (utr?: string, screenshot?: string) => void;
  onCancel: () => void;
}

type PaymentMethod = 'upi_qr' | 'card' | 'netbanking';
type GatewayStep = 'method_select' | 'upi_pay' | 'card_pay' | 'netbanking_pay' | 'processing' | 'success';

export default function PaymentGateway({ amount, onSuccess, onCancel }: PaymentGatewayProps) {
  const [step, setStep] = useState<GatewayStep>('method_select');
  const [method, setMethod] = useState<PaymentMethod | null>(null);
  
  // UPI Form States
  const [utr, setUtr] = useState('');
  const [copied, setCopied] = useState(false);
  const [screenshot, setScreenshot] = useState<string | null>(null);
  const [screenshotName, setScreenshotName] = useState('');
  
  // Card Form States
  const [cardNumber, setCardNumber] = useState('');
  const [cardName, setCardName] = useState('');
  const [cardExpiry, setCardExpiry] = useState('');
  const [cardCvv, setCardCvv] = useState('');
  
  // Netbanking State
  const [selectedBank, setSelectedBank] = useState('');

  // Processing Animation Messages
  const [processingMsg, setProcessingMsg] = useState('Initiating secure transaction session...');
  const [errorText, setErrorText] = useState<string | null>(null);

  const upiId = '8092528223@ikwik';

  // Handle UTR copy to clipboard helper
  const handleCopyUpi = () => {
    navigator.clipboard.writeText(upiId);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  // Simulate progress transition messages
  useEffect(() => {
    if (step === 'processing') {
      const messages = [
        'Connecting with banking payment gateway...',
        'Checking authorization token...',
        'Confirming instant settlement ledger update...',
        'Finalizing transaction...'
      ];
      let msgIdx = 0;
      const interval = setInterval(() => {
        if (msgIdx < messages.length) {
          setProcessingMsg(messages[msgIdx]);
          msgIdx++;
        } else {
          clearInterval(interval);
          setStep('success');
        }
      }, 1200);

      return () => clearInterval(interval);
    }
  }, [step]);

  // Handle UPI form submit
  const handleUpiSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (utr.trim().length !== 12 || !/^\d+$/.test(utr)) {
      setErrorText('Please enter a valid 12-digit numerical UPI Ref / UTR number.');
      return;
    }
    if (!screenshot) {
      setErrorText('Please upload a screenshot of your recharge transaction as proof.');
      return;
    }
    setErrorText(null);
    setStep('processing');
  };

  // Handle Card form submit
  const handleCardSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (cardNumber.replace(/\s+/g, '').length < 16) {
      setErrorText('Please enter a valid 16-digit credit/debit card number.');
      return;
    }
    if (cardExpiry.length < 5) {
      setErrorText('Please specify card expiry date as MM/YY.');
      return;
    }
    if (cardCvv.length < 3) {
      setErrorText('Please enter 3-digit CVV pin.');
      return;
    }
    setErrorText(null);
    setStep('processing');
  };

  // Handle Bank Select
  const handleBankSubmit = (bank: string) => {
    setSelectedBank(bank);
    setStep('processing');
  };

  // Format Card Number inline
  const handleCardNumberChange = (val: string) => {
    const clean = val.replace(/\D/g, '').slice(0, 16);
    const parts = clean.match(/.{1,4}/g);
    setCardNumber(parts ? parts.join(' ') : clean);
  };

  // Format Expiry MM/YY
  const handleCardExpiryChange = (val: string) => {
    const clean = val.replace(/\D/g, '').slice(0, 4);
    if (clean.length >= 2) {
      setCardExpiry(`${clean.slice(0, 2)}/${clean.slice(2)}`);
    } else {
      setCardExpiry(clean);
    }
  };

  return (
    <div className="bg-white rounded-3xl w-full max-w-sm overflow-hidden shadow-2xl border border-slate-100 flex flex-col" id="payment_gateway_widget">
      {/* Dynamic Secure Header */}
      <div className="bg-[#1976d2] p-5 text-white flex justify-between items-center relative overflow-hidden">
        <div className="absolute top-0 right-0 w-32 h-32 bg-white/5 rounded-full blur-xl pointer-events-none" />
        <div className="space-y-0.5">
          <p className="text-[10px] font-extrabold uppercase tracking-widest text-blue-100">SECURE TRANSACTION PORTAL</p>
          <h3 className="text-sm font-black uppercase tracking-wider flex items-center gap-1.5">
            <Lock className="h-4 w-4 text-emerald-400 fill-emerald-400" />
            <span>Secure Checkout</span>
          </h3>
        </div>
        <div className="text-right">
          <span className="text-[10px] text-blue-200 block font-bold uppercase tracking-wider">Payable Amount</span>
          <span className="font-mono text-base font-black text-yellow-300">₹{amount.toFixed(2)}</span>
        </div>
      </div>

      {/* Step Contents */}
      <div className="p-5 flex-1 flex flex-col min-h-[300px] justify-between">
        
        {/* STEP 1: METHOD SELECTOR */}
        {step === 'method_select' && (
          <div className="space-y-4 flex-1 flex flex-col justify-between">
            <div className="space-y-3">
              <span className="text-[10px] font-black uppercase tracking-widest text-slate-400 block mb-2">Select Payment Method</span>
              
              {/* UPI Option */}
              <button
                onClick={() => { setMethod('upi_qr'); setStep('upi_pay'); }}
                className="w-full p-4 rounded-xl border border-slate-150 hover:border-[#1976d2] hover:bg-slate-50/50 transition-all flex items-center justify-between text-left group cursor-pointer"
              >
                <div className="flex items-center gap-3">
                  <div className="w-10 h-10 rounded-lg bg-indigo-50 flex items-center justify-center text-[#1976d2] group-hover:scale-105 transition-transform">
                    <QrCode className="w-5 h-5" />
                  </div>
                  <div>
                    <h4 className="text-xs font-bold text-slate-700">UPI Instant QR / App</h4>
                    <p className="text-[10px] text-slate-400 font-medium">Pay via GPay, PhonePe, Paytm, or BHIM</p>
                  </div>
                </div>
                <ChevronRight className="w-4 h-4 text-slate-300 group-hover:text-[#1976d2] transition-colors" />
              </button>

              {/* Card Option */}
              <button
                onClick={() => { setMethod('card'); setStep('card_pay'); }}
                className="w-full p-4 rounded-xl border border-slate-150 hover:border-[#1976d2] hover:bg-slate-50/50 transition-all flex items-center justify-between text-left group cursor-pointer"
              >
                <div className="flex items-center gap-3">
                  <div className="w-10 h-10 rounded-lg bg-rose-50 flex items-center justify-center text-rose-500 group-hover:scale-105 transition-transform">
                    <CreditCard className="w-5 h-5" />
                  </div>
                  <div>
                    <h4 className="text-xs font-bold text-slate-700">Credit / Debit Card</h4>
                    <p className="text-[10px] text-slate-400 font-medium">All major banks supported securely</p>
                  </div>
                </div>
                <ChevronRight className="w-4 h-4 text-slate-300 group-hover:text-[#1976d2] transition-colors" />
              </button>

              {/* Netbanking Option */}
              <button
                onClick={() => { setMethod('netbanking'); setStep('netbanking_pay'); }}
                className="w-full p-4 rounded-xl border border-slate-150 hover:border-[#1976d2] hover:bg-slate-50/50 transition-all flex items-center justify-between text-left group cursor-pointer"
              >
                <div className="flex items-center gap-3">
                  <div className="w-10 h-10 rounded-lg bg-emerald-50 flex items-center justify-center text-emerald-600 group-hover:scale-105 transition-transform">
                    <Globe className="w-5 h-5" />
                  </div>
                  <div>
                    <h4 className="text-xs font-bold text-slate-700">Net Banking</h4>
                    <p className="text-[10px] text-slate-400 font-medium">Direct secure transfer from your bank</p>
                  </div>
                </div>
                <ChevronRight className="w-4 h-4 text-slate-300 group-hover:text-[#1976d2] transition-colors" />
              </button>
            </div>

            <div className="pt-4 border-t border-slate-100 flex gap-2.5 items-center justify-between">
              <span className="text-[9px] text-slate-400 font-semibold uppercase tracking-wider flex items-center gap-1">
                <Lock className="w-3 h-3 text-slate-400" />
                PCI-DSS Compliant
              </span>
              <button
                onClick={onCancel}
                className="px-4 py-2 text-slate-500 hover:text-slate-700 text-xs font-bold uppercase tracking-wider cursor-pointer"
              >
                Cancel
              </button>
            </div>
          </div>
        )}

        {/* STEP 2: UPI PAYMENT SCREEN */}
        {step === 'upi_pay' && (
          <form onSubmit={handleUpiSubmit} className="space-y-4 flex-1 flex flex-col justify-between">
            <div className="space-y-3">
              <button
                type="button"
                onClick={() => { setStep('method_select'); setErrorText(null); }}
                className="text-[10px] text-slate-400 hover:text-slate-600 font-bold uppercase tracking-wider flex items-center gap-1 mb-2"
              >
                <ArrowLeft className="w-3.5 h-3.5" /> Back to methods
              </button>

              <div className="bg-slate-50 rounded-2xl p-4 border border-slate-100 text-center space-y-3 relative">
                <span className="text-[9px] font-extrabold uppercase tracking-wider text-slate-400 block">Scan QR Code using any UPI App</span>
                
                {/* Dynamic QR code */}
                <div className="flex justify-center">
                  <div className="bg-white p-2.5 rounded-xl border border-slate-150 inline-block">
                    <img
                      src={`https://api.qrserver.com/v1/create-qr-code/?size=140x140&data=upi://pay?pa=${upiId}%26pn=FastPredict%26am=${amount}%26cu=INR`}
                      alt="UPI Pay QR"
                      className="w-32 h-32"
                    />
                  </div>
                </div>

                {/* UPI ID Copy Field */}
                <div className="flex items-center justify-between bg-white border border-slate-200 rounded-lg px-3 py-1.5 text-xs">
                  <span className="font-mono font-bold text-slate-600">{upiId}</span>
                  <button
                    type="button"
                    onClick={handleCopyUpi}
                    className="p-1 text-[#1976d2] hover:bg-slate-100 rounded transition-colors cursor-pointer"
                    title="Copy UPI ID"
                  >
                    {copied ? <Check className="w-4 h-4 text-emerald-500" /> : <Copy className="w-4 h-4" />}
                  </button>
                </div>
              </div>

              {/* UTR Input Form */}
              <div className="space-y-1">
                <label className="text-[10px] font-extrabold uppercase tracking-widest text-slate-400 block">Enter 12-Digit Transaction Ref / UTR No.</label>
                <input
                  type="text"
                  placeholder="e.g. 419082937123"
                  value={utr}
                  onChange={(e) => setUtr(e.target.value.replace(/\D/g, '').slice(0, 12))}
                  className="w-full bg-slate-50 border border-slate-200 focus:border-[#1976d2] focus:outline-none rounded-xl px-3.5 py-2.5 text-xs font-mono font-semibold text-slate-700"
                  required
                />
                <p className="text-[9px] text-slate-400 font-semibold leading-relaxed">
                  Tip: Copy the 12-digit reference number from GPay / PhonePe payment confirmation history screen.
                </p>
              </div>

              {/* Screenshot Proof Uploader */}
              <div className="space-y-1">
                <label className="text-[10px] font-extrabold uppercase tracking-widest text-slate-400 block">Upload Screenshot Proof</label>
                <div className="relative border-2 border-dashed border-slate-200 hover:border-[#1976d2] transition-colors rounded-xl p-3 bg-slate-50 text-center cursor-pointer">
                  <input
                    type="file"
                    accept="image/*"
                    onChange={(e) => {
                      const file = e.target.files?.[0];
                      if (file) {
                        setScreenshotName(file.name);
                        const reader = new FileReader();
                        reader.onload = (event) => {
                          if (event.target?.result) {
                            setScreenshot(event.target.result as string);
                          }
                        };
                        reader.readAsDataURL(file);
                      }
                    }}
                    className="absolute inset-0 w-full h-full opacity-0 cursor-pointer"
                  />
                  {screenshot ? (
                    <div className="space-y-1.5 flex flex-col items-center">
                      <div className="flex items-center gap-1.5 text-emerald-600 font-bold text-[11px]">
                        <Check className="w-3.5 h-3.5" />
                        <span>Screenshot Uploaded!</span>
                      </div>
                      <p className="text-[10px] text-slate-500 truncate max-w-[200px] font-mono">{screenshotName}</p>
                      <img src={screenshot} alt="Preview" className="w-16 h-16 object-cover rounded-lg border border-slate-200 mt-1 shadow-sm" />
                    </div>
                  ) : (
                    <div className="space-y-1">
                      <span className="text-xs font-bold text-[#1976d2]">Choose Image or Take Screenshot</span>
                      <p className="text-[9px] text-slate-400 font-medium">PNG, JPG or JPEG formatted receipt image</p>
                    </div>
                  )}
                </div>
              </div>

              {errorText && (
                <div className="p-2.5 bg-rose-50 text-rose-500 border border-rose-100 text-[10px] font-bold rounded-lg flex items-center gap-1.5">
                  <AlertCircle className="w-3.5 h-3.5 text-rose-500 shrink-0" />
                  <span>{errorText}</span>
                </div>
              )}
            </div>

            <div className="pt-3 border-t border-slate-100 flex flex-col gap-2.5">
              {!screenshot || utr.trim().length !== 12 ? (
                <div className="p-2 bg-amber-50 text-amber-600 border border-amber-100 text-[9px] font-bold rounded-lg text-center">
                  ⚠️ 12-digit UTR and Screenshot proof are both required to submit.
                </div>
              ) : (
                <div className="p-2 bg-emerald-50 text-emerald-600 border border-emerald-100 text-[9px] font-bold rounded-lg text-center flex items-center justify-center gap-1">
                  <Check className="w-3.5 h-3.5" /> Ready to submit to Admin for verification.
                </div>
              )}
              <div className="flex gap-3 justify-end">
                <button
                  type="button"
                  onClick={onCancel}
                  className="px-4 py-2 text-slate-500 hover:text-slate-700 text-xs font-bold uppercase tracking-wider cursor-pointer"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={utr.trim().length !== 12 || !screenshot}
                  className={`px-5 py-2.5 font-bold text-xs uppercase tracking-wider rounded-xl shadow-md transition-all ${
                    utr.trim().length === 12 && screenshot
                      ? 'bg-emerald-600 hover:bg-emerald-700 text-white cursor-pointer hover:shadow-lg'
                      : 'bg-slate-200 text-slate-400 cursor-not-allowed shadow-none'
                  }`}
                >
                  Submit Details
                </button>
              </div>
            </div>
          </form>
        )}

        {/* STEP 3: CARD PAYMENT SCREEN */}
        {step === 'card_pay' && (
          <form onSubmit={handleCardSubmit} className="space-y-4 flex-1 flex flex-col justify-between">
            <div className="space-y-3">
              <button
                type="button"
                onClick={() => { setStep('method_select'); setErrorText(null); }}
                className="text-[10px] text-slate-400 hover:text-slate-600 font-bold uppercase tracking-wider flex items-center gap-1 mb-1"
              >
                <ArrowLeft className="w-3.5 h-3.5" /> Back to methods
              </button>

              {/* Visual mini Credit Card */}
              <div className="bg-gradient-to-br from-slate-800 to-slate-950 p-4 rounded-2xl text-white space-y-4 shadow-md border border-slate-750 font-mono select-none">
                <div className="flex justify-between items-center">
                  <span className="text-[10px] uppercase font-bold tracking-widest text-slate-400">Card Sandbox</span>
                  <CreditCard className="w-6 h-6 text-slate-400" />
                </div>
                <div className="space-y-1.5">
                  <p className="text-xs tracking-widest text-center py-1">
                    {cardNumber || '••••  ••••  ••••  ••••'}
                  </p>
                  <div className="flex justify-between text-[10px] uppercase font-bold text-slate-400">
                    <div>
                      <span className="text-[8px] block text-slate-500">Holder</span>
                      <span className="truncate max-w-[120px] inline-block">{cardName || 'YOUR NAME'}</span>
                    </div>
                    <div>
                      <span className="text-[8px] block text-slate-500">Expires</span>
                      <span>{cardExpiry || 'MM/YY'}</span>
                    </div>
                  </div>
                </div>
              </div>

              <div className="space-y-2.5">
                <div className="space-y-1">
                  <label className="text-[9px] font-black uppercase text-slate-400 block">Card Number</label>
                  <input
                    type="text"
                    placeholder="4111 2222 3333 4444"
                    value={cardNumber}
                    onChange={(e) => handleCardNumberChange(e.target.value)}
                    className="w-full bg-slate-50 border border-slate-200 focus:border-[#1976d2] focus:outline-none rounded-xl px-3 py-2 text-xs font-mono font-bold text-slate-700"
                    required
                  />
                </div>

                <div className="grid grid-cols-2 gap-3">
                  <div className="space-y-1">
                    <label className="text-[9px] font-black uppercase text-slate-400 block">Expiry Date</label>
                    <input
                      type="text"
                      placeholder="MM/YY"
                      value={cardExpiry}
                      onChange={(e) => handleCardExpiryChange(e.target.value)}
                      className="w-full bg-slate-50 border border-slate-200 focus:border-[#1976export interface UserAccount {

