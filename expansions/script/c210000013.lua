--The Swampnemic Dying Morass and In Betweens
--Field Spell
local s,id=GetID()

function s.initial_effect(c)
    --Activate
    local e0=Effect.CreateEffect(c)
    e0:SetType(EFFECT_TYPE_ACTIVATE)
    e0:SetCode(EVENT_FREE_CHAIN)
    c:RegisterEffect(e0)

    --[[Effect 1: Your opponent cannot target Aqua monsters you control that have
         an Equip Card equipped to them as targets of card effects.--]]
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_BE_EFFECT_TARGET)
    e1:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
    e1:SetRange(LOCATION_FZONE)
    e1:SetTargetRange(LOCATION_MZONE,0)
    e1:SetTarget(s.tglimit)
    e1:SetValue(aux.tgoval)
    c:RegisterEffect(e1)

    --[[Effect 2 (Quick): Once per turn, if your opponent activates a card effect:
         You can return 1 Aqua Fusion Monster from your GY or field to the Extra Deck;
         negate that activation, then you can equip that card to an Aqua Fusion Monster you control.--]]
    local e2=Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id,0))
    e2:SetCategory(CATEGORY_DISABLE)
    e2:SetType(EFFECT_TYPE_QUICK_O)
    e2:SetCode(EVENT_CHAINING)
    e2:SetRange(LOCATION_FZONE)
    e2:SetCountLimit(1,{id,0})
    e2:SetCondition(s.negcon)
    e2:SetCost(s.negcost)
    e2:SetOperation(s.negop)
    c:RegisterEffect(e2)

    --[[Effect 3 (Ignition): Once per turn: You can discard 1 Aqua monster;
         apply 1 of these effects.
         ● Set 1 "Swampnemic" Spell/Trap from your Deck. It can be activated this turn.
         ● Add 1 Aqua monster from your Deck to your hand with the same Level as the discarded monster.--]]
    local e3=Effect.CreateEffect(c)
    e3:SetDescription(aux.Stringid(id,1))
    e3:SetCategory(CATEGORY_TOHAND+CATEGORY_SEARCH)
    e3:SetType(EFFECT_TYPE_IGNITION)
    e3:SetRange(LOCATION_FZONE)
    e3:SetCountLimit(1,{id,1})
    e3:SetCost(s.setcost)
    e3:SetTarget(s.settg)
    e3:SetOperation(s.setop)
    c:RegisterEffect(e3)
end

-- ============================================
-- EFFECT 1: Protection for equipped Aqua monsters
-- ============================================
function s.tglimit(e,c)
    return c:IsRace(RACE_AQUA) and c:GetEquipCount()>0
end

-- ============================================
-- EFFECT 2: Negate + Optional Equip negated card
-- ============================================

function s.negcon(e,tp,eg,ep,ev,re,r,rp)
    return rp==1-tp
end

-- Filter: Aqua Fusion Monster (GY or field) that can return to Extra Deck
function s.tdfilter(c)
    return c:IsRace(RACE_AQUA) and c:IsType(TYPE_FUSION) and c:IsAbleToExtra()
end

-- Cost: return 1 Aqua Fusion from GY or field to Extra Deck
function s.negcost(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.IsExistingMatchingCard(s.tdfilter,tp,LOCATION_GRAVE+LOCATION_MZONE,0,1,nil)
    end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TODECK)
    local g=Duel.SelectMatchingCard(tp,s.tdfilter,tp,LOCATION_GRAVE+LOCATION_MZONE,0,1,1,nil)
    Duel.SendtoDeck(g,nil,SEQ_DECKSHUFFLE,REASON_COST)
end

-- Filter: Aqua Fusion Monster you control (for equip target)
function s.fusfilter(c)
    return c:IsFaceup() and c:IsRace(RACE_AQUA) and c:IsType(TYPE_FUSION)
end

-- Operation: Negate activation, then optionally equip the negated card
function s.negop(e,tp,eg,ep,ev,re,r,rp)
    -- Guardar referencia a la carta del oponente ANTES de negar
    local rc=re:GetHandler()

    -- Negar la activación
    if not Duel.NegateActivation(ev) then return end

    -- Opcional: equipar la carta negada a un Aqua Fusion que controles
    if rc and rc:IsRelateToEffect(re)
       and Duel.IsExistingMatchingCard(s.fusfilter,tp,LOCATION_MZONE,0,1,nil)
       and Duel.SelectYesNo(tp,aux.Stringid(id,4)) then

        Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
        local ec=Duel.SelectMatchingCard(tp,s.fusfilter,tp,LOCATION_MZONE,0,1,1,nil):GetFirst()
        if not ec then return end

        -- Mover la carta a la zona S/T, cambiarla a Equip, y equiparla
        s.equipop(e,tp,rc,ec)
    end
end

-- Función auxiliar para equipar cualquier carta correctamente
function s.equipop(e,tp,rc,ec)
    -- 1. Mover la carta negada a la zona de Magia/Trampa del jugador (boca arriba)
    if rc:IsLocation(LOCATION_ONFIELD) and rc:IsControler(1-tp) then
        Duel.GetControl(rc,tp)
    end

    -- Mover a zona S/T (funciona desde mano, GY, campo, removed)
    if rc:IsFacedown() then
        Duel.ChangePosition(rc,POS_FACEUP)
    end

    -- Determinar si es Spell o Trap para mantener su super-tipo
    local stype=TYPE_SPELL
    if rc:IsType(TYPE_TRAP) then
        stype=TYPE_TRAP
    end

    -- 2. Cambiar el tipo de la carta a Equip + su tipo original (Spell/Trap)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_CHANGE_TYPE)
    e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
    e1:SetValue(TYPE_EQUIP+stype)
    e1:SetReset(RESET_EVENT+RESETS_STANDARD)
    rc:RegisterEffect(e1)

    -- 3. Mover a la zona S/T del jugador (necesario si viene de mano/GY)
    if not rc:IsLocation(LOCATION_SZONE) then
        Duel.MoveToField(rc,tp,tp,LOCATION_SZONE,POS_FACEUP,true)
    end

    -- 4. Equipar al monstruo
    Duel.Equip(tp,rc,ec)

    -- 5. Aplicar límite de equipamiento (solo este monstruo puede usarla)
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_SINGLE)
    e2:SetCode(EFFECT_EQUIP_LIMIT)
    e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
    e2:SetLabelObject(ec)
    e2:SetValue(s.eqlimit)
    e2:SetReset(RESET_EVENT+RESETS_STANDARD)
    rc:RegisterEffect(e2)
end

function s.eqlimit(e,c)
    return c==e:GetLabelObject()
end

-- ============================================
-- EFFECT 3: Discard Aqua → Set Swampnemic S/T (activable this turn) OR search Aqua same Level
-- ============================================

-- Cost: discard 1 Aqua monster
function s.setcost(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.IsExistingMatchingCard(s.discfilter,tp,LOCATION_HAND,0,1,nil) end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DISCARD)
    local g=Duel.SelectMatchingCard(tp,s.discfilter,tp,LOCATION_HAND,0,1,1,nil)
    local tc=g:GetFirst()
    e:SetLabel(tc:GetLevel())
    Duel.SendtoGrave(g,REASON_COST+REASON_DISCARD)
end

function s.discfilter(c)
    return c:IsRace(RACE_AQUA) and c:IsType(TYPE_MONSTER) and c:IsDiscardable()
end

-- Filter option 1: Swampnemic Spell/Trap settable from Deck
function s.setfilter(c)
    return c:IsSetCard(0x1389) and c:IsType(TYPE_SPELL+TYPE_TRAP) and c:IsSSetable()
end

-- Filter option 2: Aqua monster with same Level as discarded
function s.thfilter(c,lv)
    return c:IsRace(RACE_AQUA) and c:IsLevel(lv) and c:IsAbleToHand()
end

-- Target: choose option and select the card
function s.settg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
    local lv=e:GetLabel()
    local b1=Duel.IsExistingMatchingCard(s.setfilter,tp,LOCATION_DECK,0,1,nil)
    local b2=Duel.IsExistingMatchingCard(s.thfilter,tp,LOCATION_DECK,0,1,nil,lv)

    if chk==0 then return b1 or b2 end

    local op=0
    if b1 and b2 then
        op=Duel.SelectOption(tp,aux.Stringid(id,2),aux.Stringid(id,3))
    elseif b1 then
        op=0
    else
        op=1
    end

    if op==0 then
        Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SET)
        local g=Duel.SelectMatchingCard(tp,s.setfilter,tp,LOCATION_DECK,0,1,1,nil)
        Duel.SetTargetCard(g)
    else
        Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_ATOHAND)
        local g=Duel.SelectMatchingCard(tp,s.thfilter,tp,LOCATION_DECK,0,1,1,nil,lv)
        Duel.SetTargetCard(g)
        Duel.SetOperationInfo(0,CATEGORY_TOHAND,g,1,tp,LOCATION_DECK)
    end
end

-- Operation: execute chosen option
function s.setop(e,tp,eg,ep,ev,re,r,rp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsRelateToEffect(e) then return end

    if tc:IsType(TYPE_SPELL+TYPE_TRAP) then
        -- Set the Spell/Trap
        Duel.SSet(tp,tc)
        -- Allow activation this turn
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_TRAP_ACT_IN_SET_TURN)
        e1:SetProperty(EFFECT_FLAG_SET_AVAILABLE)
        e1:SetReset(RESET_EVENT+RESETS_STANDARD)
        tc:RegisterEffect(e1)
        local e2=e1:Clone()
        e2:SetCode(EFFECT_QP_ACT_IN_SET_TURN)
        tc:RegisterEffect(e2)
    else
        -- Add Aqua monster to hand
        Duel.SendtoHand(tc,nil,REASON_EFFECT)
        Duel.ConfirmCards(1-tp,tc)
    end
end