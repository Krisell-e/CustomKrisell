--Neuron Swampnemic
--Monstruo de Fusión de Efecto | AGUA | Aqua | Nivel 3 | ATK 1000 / DEF 1000
--2 monstruos Aqua de Nivel 3
local s,id=GetID()

function s.initial_effect(c)
    --Fusion Summon
    c:EnableReviveLimit()
    Fusion.AddProcMixN(c,true,false,aux.FilterBoolFunctionEx(Card.IsRace,RACE_AQUA),2)

    --[[ Efecto 1: Si esta carta es Invocada de Modo Especial:
         añade a tu mano 1 monstruo Aqua de Nivel 3 o inferior en tu Deck,
         y después, si todos los monstruos que controlas son Aqua, Invócalo de Modo Especial.
         (Solo puedes usar este efecto de "Neuron Swampnemic" una vez por turno.) ]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_TOHAND+CATEGORY_SEARCH+CATEGORY_SPECIAL_SUMMON)
    e1:SetType(EFFECT_TYPE_TRIGGER_O+EFFECT_TYPE_SINGLE)
    e1:SetProperty(EFFECT_FLAG_DELAY)
    e1:SetCode(EVENT_SPSUMMON_SUCCESS)
    e1:SetCountLimit(1,{id,0})
    e1:SetTarget(s.thtg)
    e1:SetOperation(s.thop)
    c:RegisterEffect(e1)

    --[[ Efecto 2 (Rápido): Puedes devolver esta carta al Deck Extra;
         Coloca 1 carta Mágica/Trampa "Swampnemic" directamente desde tu Deck.
         (Solo puedes usar este efecto de "Neuron Swampnemic" una vez por turno.) ]]
    local e2=Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id,1))
    e2:SetCategory(CATEGORY_TODECK)
    e2:SetType(EFFECT_TYPE_QUICK_O)
    e2:SetCode(EVENT_FREE_CHAIN)
    e2:SetHintTiming(0,TIMINGS_CHECK_MONSTER+TIMING_MAIN_END)
    e2:SetRange(LOCATION_MZONE)
    e2:SetCountLimit(1,{id,1})
    e2:SetCost(s.setcost)
    e2:SetTarget(s.settg)
    e2:SetOperation(s.setop)
    c:RegisterEffect(e2)
end

-- ============================================
-- PROCEDIMIENTO DE FUSIÓN (Contact Fusion desde mano/campo)
-- ============================================
function s.contactfil(tp)
    return Duel.GetMatchingGroup(Card.IsAbleToGraveAsCost,tp,LOCATION_ONFIELD,0,nil)
end
function s.contactop(g,tp)
    Duel.SendtoGrave(g,REASON_COST+REASON_MATERIAL)
end
function s.splimit(e,se,sp,st)
    return e:GetHandler():GetLocation()~=LOCATION_EXTRA
end

-- ============================================
-- EFECTO 1: Buscar Aqua Nivel 3 o menor → Invocar si todo tu campo es Aqua
-- ============================================

-- Filter: Aqua Nivel <= 3 que se pueda añadir a la mano
function s.thfilter(c)
    return c:IsRace(RACE_AQUA) and c:IsLevelBelow(3) and c:IsAbleToHand()
end

-- Verifica si todos los monstruos que controlas son Aqua
function s.aquaonlycheck(tp)
    local g=Duel.GetFieldGroup(tp,LOCATION_MZONE,0)
    if #g==0 then return true end
    return g:FilterCount(Card.IsRace,nil,RACE_AQUA)==#g
end

-- Target
function s.thtg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.IsExistingMatchingCard(s.thfilter,tp,LOCATION_DECK,0,1,nil)
    end
    Duel.SetOperationInfo(0,CATEGORY_TOHAND,nil,1,tp,LOCATION_DECK)
    Duel.SetPossibleOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_HAND)
end

-- Operation
function s.thop(e,tp,eg,ep,ev,re,r,rp)
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
    local g=Duel.SelectMatchingCard(tp,s.thfilter,tp,LOCATION_DECK,0,1,1,nil)
    if #g==0 then return end
    local tc=g:GetFirst()

    if Duel.SendtoHand(g,nil,REASON_EFFECT)>0 and tc:IsLocation(LOCATION_HAND) then
        Duel.ConfirmCards(1-tp,g)
        -- Después de añadir: si todos los monstruos que controlas son Aqua, Invocar
        if s.aquaonlycheck(tp)
           and Duel.GetLocationCount(tp,LOCATION_MZONE)>0
           and tc:IsCanBeSpecialSummoned(e,0,tp,false,false)
           and Duel.SelectYesNo(tp,aux.Stringid(id,1)) then
            Duel.SpecialSummon(tc,0,tp,tp,false,false,POS_FACEUP)
        end
    end
end

-- ============================================
-- EFECTO 2: Devolver al Extra → Colocar Spell/Trap Swampnemic desde Deck
-- ============================================

-- Costo: devolver esta carta al Deck Extra
function s.setcost(e,tp,eg,ep,ev,re,r,rp,chk)
    local c=e:GetHandler()
    if chk==0 then return c:IsAbleToExtraAsCost() end
    Duel.SendtoDeck(c,nil,SEQ_DECKSHUFFLE,REASON_COST)
end

-- Filter: Spell/Trap Swampnemic que se pueda Colocar
function s.setfilter(c)
    return c:IsSetCard(0x1389) and c:IsType(TYPE_SPELL+TYPE_TRAP) and c:IsSSetable()
end

-- Target
function s.settg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.IsExistingMatchingCard(s.setfilter,tp,LOCATION_DECK,0,1,nil)
    end
end

-- Operation
function s.setop(e,tp,eg,ep,ev,re,r,rp)
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SET)
    local g=Duel.SelectMatchingCard(tp,s.setfilter,tp,LOCATION_DECK,0,1,1,nil)
    local tc=g:GetFirst()
    if not tc then return end

    Duel.SSet(tp,tc)

    -- Permitir activación este turno
    if tc:IsType(TYPE_TRAP) then
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_TRAP_ACT_IN_SET_TURN)
        e1:SetProperty(EFFECT_FLAG_SET_AVAILABLE)
        e1:SetReset(RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_END)
        tc:RegisterEffect(e1)
    elseif tc:IsQuickPlaySpell() then
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_QP_ACT_IN_SET_TURN)
        e1:SetProperty(EFFECT_FLAG_SET_AVAILABLE)
        e1:SetReset(RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_END)
        tc:RegisterEffect(e1)
    end
end
